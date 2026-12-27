#if SQL
    public import ISO_9075_3
    public import SQL
    public import SQLite_SQL

    extension SQLite.Database {
        // UNFROZEN: it holds a database, whose own layout is still being designed.
        public struct Opening: Sendable {
            let state: State

            public init(_ open: @escaping @Sendable () async throws(ISO.`9075`.`3`.Error) -> SQLite.Database) {
                self.state = .opening(
                    Task {
                        do throws(ISO.`9075`.`3`.Error) {
                            return .success(try await open())
                        } catch {
                            return .failure(error)
                        }
                    }
                )
            }

            public init(_ database: SQLite.Database) {
                self.state = .ended(.success(database))
            }

            package init(failure: ISO.`9075`.`3`.Error) {
                self.state = .ended(.failure(failure))
            }
        }
    }

    extension SQLite.Database.Opening {
        public var database: SQLite.Database {
            get async throws(ISO.`9075`.`3`.Error) { try await ended.get() }
        }

        private var ended: Result<SQLite.Database, ISO.`9075`.`3`.Error> {
            get async {
                switch state {
                case .opening(let task): await task.value
                case .ended(let result): result
                }
            }
        }
    }

    extension SQLite.Database.Opening: ISO.`9075`.`3`.Database {
        public typealias Connection = SQLite.Connection

        @_disfavoredOverload
        nonisolated(nonsending) public func read<Value, Thrown: Swift.Error>(
            _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
        ) async throws(ISO.`9075`.`3`.Failure<Thrown>) -> sending Value {
            try await open(Thrown.self).reading(body)
        }

        @_disfavoredOverload
        nonisolated(nonsending) public func write<Value, Thrown: Swift.Error>(
            _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
        ) async throws(ISO.`9075`.`3`.Failure<Thrown>) -> sending Value {
            try await open(Thrown.self).publishing(.write, body)
        }

        @_disfavoredOverload
        nonisolated(nonsending) public func withRollback<Value, Thrown: Swift.Error>(
            _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
        ) async throws(ISO.`9075`.`3`.Failure<Thrown>) -> sending Value {
            try await open(Thrown.self).writer.run(.rollback, body)
        }

        nonisolated(nonsending) public func alter<Value, Thrown: Swift.Error>(
            _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
        ) async throws(ISO.`9075`.`3`.Failure<Thrown>) -> sending Value {
            try await open(Thrown.self).alter(body)
        }

        nonisolated(nonsending) private func open<Thrown: Swift.Error>(
            _: Thrown.Type = Thrown.self
        ) async throws(ISO.`9075`.`3`.Failure<Thrown>) -> SQLite.Database {
            switch await ended {
            case .success(let database): return database
            case .failure(let error): throw .database(error)
            }
        }
    }

    extension SQLite.Database.Opening {
        nonisolated(nonsending) public func read<Value>(
            _ body: sending (borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> sending Value
        ) async throws(ISO.`9075`.`3`.Error) -> sending Value {
            try await database.read(body)
        }

        @_disfavoredOverload
        nonisolated(nonsending) public func write<Value, Thrown: Swift.Error>(
            transaction: ISO.`9075`.`3`.Transaction,
            _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
        ) async throws(ISO.`9075`.`3`.Failure<Thrown>) -> sending Value {
            try await open(Thrown.self).publishing(transaction.scope, body)
        }

        nonisolated(nonsending) public func write<Value>(
            transaction: ISO.`9075`.`3`.Transaction,
            _ body: sending (borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> sending Value
        ) async throws(ISO.`9075`.`3`.Error) -> sending Value {
            try await database.write(transaction: transaction, body)
        }

        @_disfavoredOverload
        public func read<Value, Thrown: Swift.Error>(
            _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
        ) throws(ISO.`9075`.`3`.Failure<Thrown>) -> sending Value {
            switch now {
            case .success(let database): return try database.read(body)
            case .failure(let error): throw .database(error)
            }
        }

        public func read<Value>(
            _ body: sending (borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> sending Value
        ) throws(ISO.`9075`.`3`.Error) -> sending Value {
            try now.get().read(body)
        }

        private var now: Result<SQLite.Database, ISO.`9075`.`3`.Error> {
            switch state {
            case .opening: .failure(.connection("The database is still opening. Await the read, or read once it is open."))
            case .ended(let result): result
            }
        }
    }

    extension SQLite.Database.Opening: SQL.Follow.Database {
        public func follow<Value: Equatable & Sendable>(
            on isolation: isolated any Actor,
            _ body: @escaping @Sendable (borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Value
        ) async throws(ISO.`9075`.`3`.Error) -> SQL.Follow.Read<Value> {
            try await database.follow(on: isolation, body)
        }

        public func commits(to tables: [String]? = nil) -> AsyncStream<Void> {
            if case .ended(.success(let database)) = state { return database.commits(to: tables) }
            return AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
                let task = Task {
                    do throws(ISO.`9075`.`3`.Error) {
                        let database = try await database
                        for await _ in database.commits(to: tables) { continuation.yield(()) }
                    } catch {}
                    continuation.finish()
                }
                continuation.onTermination = { _ in task.cancel() }
            }
        }
    }
#endif
