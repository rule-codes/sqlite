#if SQL
    public import ISO_9075_3
    public import SQL
    public import SQLite_SQL

    extension SQLite.Database {
        @frozen public struct Opening: Sendable {
            let opened: Task<Result<SQLite.Database, ISO.`9075`.`3`.Error>, Never>

            public init(_ open: @escaping @Sendable () async throws(ISO.`9075`.`3`.Error) -> SQLite.Database) {
                self.opened = Task {
                    do throws(ISO.`9075`.`3`.Error) {
                        return .success(try await open())
                    } catch {
                        return .failure(error)
                    }
                }
            }
        }
    }

    extension SQLite.Database.Opening {
        public var database: SQLite.Database {
            get async throws(ISO.`9075`.`3`.Error) { try await opened.value.get() }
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

        nonisolated(nonsending) private func open<Thrown: Swift.Error>(
            _: Thrown.Type = Thrown.self
        ) async throws(ISO.`9075`.`3`.Failure<Thrown>) -> SQLite.Database {
            switch await opened.value {
            case .success(let database): return database
            case .failure(let error): throw .database(error)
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
            AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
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
