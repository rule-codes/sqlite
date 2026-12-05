#if Observation
    public import SQLite_SQL
    public import ISO_9075_Call_Level_Interface
    public import Observation

    extension SQLite.Observed {
        /// The value of a request, kept up to date: the value when the store started, then the value each later write
        /// leaves.
        ///
        /// When a write returns, every store that follows the database holds what was written: the write waits for the
        /// store's loop on the main actor. A request whose value is `Equatable` changes the store only when its value does.
        ///
        /// It is observed by hand, not with `@Observable`: inside `SQLite` the macro's `Observation.ObservationRegistrar`
        /// would name ``SQLite/Observation``.
        @MainActor
        public final class Store<Value: Sendable>: Observable {
            private let registrar = ObservationRegistrar()
            private var storedValue: Value
            private var storedFailure: ISO.`9075`.Error?
            private var storedIsLoading = false

            /// The loop over the followed read. It is the only task that asks the read for its next answer.
            private var following: Task<Void, Never>?

            /// Counts the starts, so that a start that was replaced while it waited knows it.
            private var generation = 0

            public init(value: Value) {
                storedValue = value
            }

            public convenience init(
                value: Value,
                _ request: some SQLite.Request<Value>,
                database: SQLite.Database,
                scheduling scheduler: SQLite.Scheduler = .immediate
            ) {
                self.init(value: value)
                start(request, database: database, scheduling: scheduler)
            }

            isolated deinit {
                following?.cancel()
            }
        }
    }

    extension SQLite.Observed.Store {
        /// One fetch of the request: its value, or the error reading it gave. A read that fails is an answer, so the
        /// store keeps following after it.
        typealias Answer = Result<Value, ISO.`9075`.Error>

        public private(set) var value: Value {
            get {
                registrar.access(self, keyPath: \.value)
                return storedValue
            }
            set {
                registrar.withMutation(of: self, keyPath: \.value) { storedValue = newValue }
            }
        }

        /// The error the last fetch gave; `nil` once a fetch gives a value.
        public private(set) var failure: ISO.`9075`.Error? {
            get {
                registrar.access(self, keyPath: \.failure)
                return storedFailure
            }
            set {
                registrar.withMutation(of: self, keyPath: \.failure) { storedFailure = newValue }
            }
        }

        @available(*, deprecated, renamed: "failure")
        // swift-linter:disable:next compound identifier
        // REASON: a deprecated forwarder keeps its old name for one landing.
        public var loadError: ISO.`9075`.Error? { failure }

        public private(set) var isLoading: Bool {
            get {
                registrar.access(self, keyPath: \.isLoading)
                return storedIsLoading
            }
            set {
                registrar.withMutation(of: self, keyPath: \.isLoading) { storedIsLoading = newValue }
            }
        }

        /// Replaces the value with the request's and follows it, as sqlite-data's `load`: returns once the first value
        /// is in, or throws its error; the observation lasts until ``cancel()`` or the returned subscription is cancelled.
        /// A start made while this one waits for its first value replaces it: this one then throws the diagnostic of a
        /// cancelled read, whose state is `operationCanceled`.
        @discardableResult
        public func load(
            _ request: some SQLite.Request<Value>,
            database: SQLite.Database,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) async throws(ISO.`9075`.Error) -> SQLite.Observed.Subscription {
            let generation = begin()
            let followed: (first: Answer, later: SQLite.Observation<Answer>)
            do throws(ISO.`9075`.Error) {
                followed = try await database.following(same: Self.same, Self.body(request))
            } catch {
                guard generation == self.generation else { throw ISO.`9075`.Error(SQLite.Error.cancelled) }
                isLoading = false
                failure = error
                throw error
            }
            guard generation == self.generation else { throw ISO.`9075`.Error(SQLite.Error.cancelled) }
            receive(followed.first)
            follow(followed.later, scheduling: scheduler)
            if let failure { throw failure }
            return SQLite.Observed.Subscription(store: self)
        }

        /// Starts following the request with its first value in on return, as the property wrappers do. The first
        /// value is read on the writer, on the caller's thread: it waits for a write that is running.
        func start(
            _ request: some SQLite.Request<Value>,
            database: SQLite.Database,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) {
            _ = begin()
            do throws(ISO.`9075`.Error) {
                let followed = try database.following(on: MainActor.shared, same: Self.same, Self.body(request))
                receive(followed.first)
                follow(followed.later, scheduling: scheduler)
            } catch {
                isLoading = false
                failure = error
            }
        }

        public func cancel() {
            generation += 1
            following?.cancel()
            following = nil
            isLoading = false
        }

        private func begin() -> Int {
            following?.cancel()
            following = nil
            generation += 1
            isLoading = true
            return generation
        }

        /// Hands each answer to `scheduler` with no suspension between, so the write that waits for it returns after.
        private func follow(_ answers: SQLite.Observation<Answer>, scheduling scheduler: SQLite.Scheduler) {
            following = Task { [weak self] in
                do throws(ISO.`9075`.Error) {
                    for try await answer in answers {
                        guard let self else { return }
                        scheduler.deliver { self.receive(answer) }
                    }
                } catch {
                    self?.failure = error
                }
            }
        }

        private func receive(_ answer: Answer) {
            isLoading = false
            switch answer {
            case .success(let value):
                self.value = value
                failure = nil

            case .failure(let error):
                failure = error
            }
        }
    }

    extension SQLite.Observed.Store {
        nonisolated static func body(
            _ request: some SQLite.Request<Value>
        ) -> @Sendable (borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> Answer {
            { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> Answer in
                do throws(ISO.`9075`.Error) {
                    return .success(try request.fetch(connection))
                } catch {
                    return .failure(error)
                }
            }
        }

        /// Whether two answers are the same, for a value that is `Equatable`; `nil` for one that is not, and then
        /// every commit is an answer. Two errors are never the same.
        nonisolated static var same: (@Sendable (Answer, Answer) -> Bool)? {
            guard let equatable = Value.self as? any Equatable.Type else { return nil }
            return comparison(equatable)
        }

        /// Compares two answers as `Compared`, which `same` passes as `Value`'s own type.
        nonisolated private static func comparison<Compared: Equatable>(
            _: Compared.Type
        ) -> @Sendable (Answer, Answer) -> Bool {
            { old, new in
                guard case .success(let old) = old, case .success(let new) = new else { return false }
                guard let old = old as? Compared, let new = new as? Compared else { return false }
                return old == new
            }
        }
    }

    #if canImport(SwiftUI)
        public import SwiftUI

        extension SQLite.Observed.Store {
            /// ``load(_:database:scheduling:)`` with every change delivered inside `animation`, as sqlite-data's
            /// `load(_:database:animation:)`.
            @discardableResult
            public func load(
                _ request: some SQLite.Request<Value>,
                database: SQLite.Database,
                animation: Animation?
            ) async throws(ISO.`9075`.Error) -> SQLite.Observed.Subscription {
                try await load(request, database: database, scheduling: .animation(animation))
            }
        }
    #endif
#endif
