#if SQL && Observation
    public import SQLite_SQL
    public import ISO_9075_3
    public import Observation

    extension SQLite.Observed {
        @MainActor
        public final class Store<Value: Sendable>: Observable {
            private let registrar = ObservationRegistrar()
            private var storedValue: Value
            private var storedFailure: ISO.`9075`.`3`.Error?
            private var storedIsLoading = false

            private var following: Task<Void, Never>?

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
                start(request, database: SQLite.Database.Opening(database), scheduling: scheduler)
            }

            deinit {
                following?.cancel()
            }
        }
    }

    extension SQLite.Observed.Store {
        typealias Answer = Result<Value, ISO.`9075`.`3`.Error>

        public private(set) var value: Value {
            get {
                track(\.value)
                return storedValue
            }
            set {
                change(\.value) { storedValue = newValue }
            }
        }

        public private(set) var failure: ISO.`9075`.`3`.Error? {
            get {
                track(\.failure)
                return storedFailure
            }
            set {
                change(\.failure) { storedFailure = newValue }
            }
        }

        public private(set) var isLoading: Bool {
            get {
                track(\.isLoading)
                return storedIsLoading
            }
            set {
                change(\.isLoading) { storedIsLoading = newValue }
            }
        }

        private func track(_ member: KeyPath<SQLite.Observed.Store<Value>, some Any>) {
            registrar.access(self, keyPath: member)
        }

        private func change(_ member: KeyPath<SQLite.Observed.Store<Value>, some Any>, _ body: () -> Void) {
            registrar.withMutation(of: self, keyPath: member, body)
        }

        @discardableResult
        public func load(
            _ request: some SQLite.Request<Value>,
            database: SQLite.Database,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) async throws(ISO.`9075`.`3`.Error) -> SQLite.Observed.Subscription {
            let generation = begin()
            let followed: (first: Answer, later: SQLite.Follow.Read<Answer>)
            do throws(ISO.`9075`.`3`.Error) {
                followed = try await database.following(same: Self.same, Self.body(request))
            } catch {
                guard generation == self.generation else { throw ISO.`9075`.`3`.Error(SQLite.Error.cancelled) }
                isLoading = false
                failure = error
                throw error
            }
            guard generation == self.generation else { throw ISO.`9075`.`3`.Error(SQLite.Error.cancelled) }
            receive(followed.first)
            follow(followed.later, scheduling: scheduler)
            if let failure { throw failure }
            return SQLite.Observed.Subscription(store: self)
        }

        func start(
            _ request: some SQLite.Request<Value>,
            database: SQLite.Database.Opening,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) {
            let generation = begin()
            switch database.state {
            case .ended(let result): start(request, in: result, scheduling: scheduler)

            case .opening(let task):
                following = Task { [weak self] in
                    let result = await task.value
                    guard let self, generation == self.generation else { return }
                    start(request, in: result, scheduling: scheduler)
                }
            }
        }

        private func start(
            _ request: some SQLite.Request<Value>,
            in opened: Result<SQLite.Database, ISO.`9075`.`3`.Error>,
            scheduling scheduler: SQLite.Scheduler
        ) {
            do throws(ISO.`9075`.`3`.Error) {
                let followed = try opened.get().following(on: MainActor.shared, same: Self.same, Self.body(request))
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

        private func follow(_ answers: SQLite.Follow.Read<Answer>, scheduling scheduler: SQLite.Scheduler) {
            following = Task { [weak self] in
                do throws(ISO.`9075`.`3`.Error) {
                    for try await answer in answers {
                        scheduler.deliver { self?.receive(answer) }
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
        ) -> @Sendable (borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Answer {
            { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Answer in
                do throws(ISO.`9075`.`3`.Error) {
                    return .success(try request.fetch(connection))
                } catch {
                    return .failure(error)
                }
            }
        }

        nonisolated static var same: (@Sendable (Answer, Answer) -> Bool)? {
            guard let equatable = Value.self as? any Equatable.Type else { return nil }
            return comparison(equatable)
        }

        nonisolated private static func comparison<Compared: Equatable>(
            _: Compared.Type
        ) -> @Sendable (Answer, Answer) -> Bool {
            { old, new in
                guard case .success(let old) = old, case .success(let new) = new else { return false }
                return old as? Compared == new as? Compared
            }
        }
    }
#endif
