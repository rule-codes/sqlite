#if SQL
    public import ISO_9075_3
    public import SQL
    public import SQLite_SQL

    extension SQLite {
        @frozen public struct Connection: ~Copyable, ~Escapable {
            let core: Core

            @_lifetime(borrow core)
            init(_ core: borrowing Core) {
                self.core = copy core
            }
        }
    }

    extension SQLite.Connection: ISO.`9075`.`3`.Connection {
        public var dialect: SQLite { SQLite() }

        public func execute(_ statement: ISO.`9075`.`2`.Rendering) throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try core.step(statement) { _ in .proceed }
            return Cardinal(UInt(core.changes))
        }

        public func fetchAll<Value>(
            _ statement: ISO.`9075`.`2`.Rendering,
            decode: (SQLite.Connection.Row) throws(ISO.`9075`.`3`.Error) -> Value
        ) throws(ISO.`9075`.`3`.Error) -> [Value] {
            var values: [Value] = []
            try core.step(statement) { row throws(ISO.`9075`.`3`.Error) in
                values.append(try decode(row))
                return .proceed
            }
            return values
        }

        public func fetchOne<Value>(
            _ statement: ISO.`9075`.`2`.Rendering,
            decode: (SQLite.Connection.Row) throws(ISO.`9075`.`3`.Error) -> Value
        ) throws(ISO.`9075`.`3`.Error) -> Value? {
            var value: Value?
            try core.step(statement) { row throws(ISO.`9075`.`3`.Error) in
                value = try decode(row)
                return .stop
            }
            return value
        }

        public func fetchEach<Value, Thrown: Swift.Error>(
            _ statement: ISO.`9075`.`2`.Rendering,
            decode: (SQLite.Connection.Row) throws(ISO.`9075`.`3`.Error) -> Value,
            body: (Value) throws(Thrown) -> ISO.`9075`.`3`.Iteration
        ) throws(ISO.`9075`.`3`.Failure<Thrown>) {
            var thrown: Thrown?
            do throws(ISO.`9075`.`3`.Error) {
                try core.step(statement) { row throws(ISO.`9075`.`3`.Error) in
                    if !core.publishing, Task.isCancelled { throw ISO.`9075`.`3`.Error(SQLite.Error.cancelled) }
                    let value = try decode(row)
                    let guarded = core.guarded
                    core.guarded = true
                    defer { core.guarded = guarded }
                    do throws(Thrown) {
                        return try body(value)
                    } catch {
                        thrown = error
                        throw .execution("the body of a row by row read threw")
                    }
                }
            } catch {
                if let thrown { throw .body(thrown) }
                throw .database(error)
            }
        }
    }

    @available(*, unavailable)
    extension SQLite.Connection: Sendable {}

    extension SQLite.Connection {
        public var isInsideTransaction: Bool { core.isInsideTransaction }

        public func savepoint<Thrown: Swift.Error>(
            _ body: () throws(Thrown) -> Completion
        ) throws(ISO.`9075`.`3`.Failure<Thrown>) {
            try scope(
                opening: "SAVEPOINT sqlite_scope",
                keeping: "RELEASE SAVEPOINT sqlite_scope",
                undoing: "ROLLBACK TRANSACTION TO SAVEPOINT sqlite_scope; RELEASE SAVEPOINT sqlite_scope",
                body
            )
        }

        public func transaction<Thrown: Swift.Error>(
            _ body: () throws(Thrown) -> Completion
        ) throws(ISO.`9075`.`3`.Failure<Thrown>) {
            try scope(opening: "BEGIN IMMEDIATE TRANSACTION", keeping: "COMMIT TRANSACTION", undoing: "ROLLBACK TRANSACTION", body)
        }

        private func scope<Thrown: Swift.Error>(
            opening: String,
            keeping: String,
            undoing: String,
            _ body: () throws(Thrown) -> Completion
        ) throws(ISO.`9075`.`3`.Failure<Thrown>) {
            do throws(SQLite.Error) {
                try core.open(opening)
            } catch {
                throw .database(ISO.`9075`.`3`.Error(error))
            }
            let completion: Completion
            do throws(Thrown) {
                completion = try body()
            } catch {
                if core.isInsideTransaction {
                    do throws(SQLite.Error) { try core.control(undoing) } catch {}
                }
                throw .body(error)
            }
            do throws(SQLite.Error) {
                switch completion {
                case .commit: try core.control(keeping)
                case .rollback: try core.control(undoing)
                }
            } catch {
                if core.isInsideTransaction {
                    do throws(SQLite.Error) { try core.control(undoing) } catch {}
                }
                throw .database(ISO.`9075`.`3`.Error(error))
            }
        }
    }

    extension SQLite.Connection {
        public borrowing func rebuild(_ rebuilds: [SQLite.Rebuild]) throws(SQLite.Rebuild.Error) {
            guard try SQLite.Rebuild.Engine.number(self, "PRAGMA foreign_keys") == 0 else { throw .foreignKeysEnforced }
            do throws(ISO.`9075`.`3`.Failure<SQLite.Rebuild.Error>) {
                try savepoint { () throws(SQLite.Rebuild.Error) -> Completion in
                    try SQLite.Rebuild.Engine.replace(self, rebuilds)
                    return .commit
                }
            } catch {
                switch error {
                case .database(let error): throw .database(SQLite.Error(error))
                case .body(let error): throw error
                }
            }
        }
    }

    extension SQLite.Connection {
        public func execute(script: String) throws(ISO.`9075`.`3`.Error) {
            do throws(SQLite.Error) {
                try core.run(script: script)
            } catch {
                throw ISO.`9075`.`3`.Error(error)
            }
        }
    }

    extension SQLite.Connection {
        public borrowing func seed(@SQL.Seeds.Builder _ build: () -> [SQL.Seed]) throws(ISO.`9075`.`3`.Error) {
            for insert in SQL.Seeds(build) {
                try insert.execute(self)
            }
        }
    }
#endif
