#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQL_Migrations
    import SQL_Test_Support
    import SQLite_SQL
    import Standard_Library_Extensions_Test_Support
    import Testing

    @testable import SQLite

    extension SQLite.Database {
        @Suite(.hang) struct Test {
            @Suite struct Integration {}
        }
    }

    @Table("seats")
    private struct Seat {
        let id: Int
    }

    extension SQLite.Database.Test.Integration {
        @Test func `a write holds every row on SQLite, so a held select adds no clause`() throws {
            #expect(try SQLite().render(Seat.all.held().query) == SQLite().render(Seat.all.query))
        }

        @Test func `swift-sql's statements run on SQLite in memory as the laws expect`() async throws {
            #expect(try await Laws.violations(of: SQLite.Database()) == [])
        }

        @Test func `swift-sql's statements run on SQLite in a file as the laws expect`() async throws {
            #expect(try await Laws.violations(of: SQLite.Database(path: Scratch.path())) == [])
        }

        @Test func `SQLite in memory emits one observation per executed statement`() async throws {
            #expect(try await Laws.violations(observing: SQLite.Database()) == [])
        }

        @Test func `SQLite in a file emits one observation per executed statement`() async throws {
            #expect(try await Laws.violations(observing: SQLite.Database(path: Scratch.path())) == [])
        }

        @Test func `SQLite reads a schema as the Information Schema describes it`() async throws {
            let database = try SQLite.Database()
            for statement in Laws.describing { _ = try await database.execute(statement) }
            #expect(Laws.violations(of: try await database.schema(), snapshot: Laws.described) == [])
        }

        @Test func `a migrator installs on SQLite twice as once`() async throws {
            var migrator = SQL.Migrator<SQLite.Database>()
            migrator.register("notes") { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.execute(#"CREATE TABLE "notes" ("id" INTEGER PRIMARY KEY)"#)
            }
            migrator.register("titles") { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.execute(#"ALTER TABLE "notes" ADD COLUMN "title" TEXT"#)
            }
            let violations = try await Laws.violations(installing: migrator, on: SQLite.Database()) { database throws(ISO.`9075`.`3`.Error) in try await database.schema() }
            #expect(violations == [])
        }

        @Test func `the laws find a migrator that forgets what it installed`() async throws {
            var migrator = SQL.Migrator<SQLite.Database>()
            migrator.register("notes") { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.execute(#"CREATE TABLE "notes" ("id" INTEGER PRIMARY KEY)"#)
            }
            migrator.register("forget") { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.execute(#"DELETE FROM "_sql_migrations""#)
            }
            let violations = try await Laws.violations(installing: migrator, on: SQLite.Database()) { database throws(ISO.`9075`.`3`.Error) in try await database.schema() }
            #expect(violations.map(\.law) == ["a migrator installs twice", "an installed migrator has no migration pending"])
        }

        @Test func `the laws find a connection that drops the last row of every fetch`() async throws {
            let violations = try await Laws.violations(of: Dropping(base: SQLite.Database()))
            #expect(violations.map(\.law).contains("a table fetches every row it holds"))
            #expect(violations.map(\.law).contains("a join fetches each pair of rows"))
        }

        @Test func `the laws find a database whose write commits when its body throws`() async throws {
            let violations = try await Laws.violations(of: Committing(base: SQLite.Database()))
            #expect(violations.map(\.law).contains("a write whose body throws its own error rolls back every statement it ran"))
            #expect(violations.map(\.law).contains("a write whose second statement fails rolls back the first"))
        }
    }

    struct Committing: ISO.`9075`.`3`.Database {
        let base: SQLite.Database

        @_disfavoredOverload
        nonisolated(nonsending) func read<Value, Thrown: Swift.Error>(
            _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
        ) async throws(ISO.`9075`.`3`.Failure<Thrown>) -> sending Value {
            try await base.read(body)
        }

        @_disfavoredOverload
        nonisolated(nonsending) func write<Value, Thrown: Swift.Error>(
            _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
        ) async throws(ISO.`9075`.`3`.Failure<Thrown>) -> sending Value {
            try await base.write(transaction: .omitted, body)
        }

        @_disfavoredOverload
        nonisolated(nonsending) func withRollback<Value, Thrown: Swift.Error>(
            _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
        ) async throws(ISO.`9075`.`3`.Failure<Thrown>) -> sending Value {
            try await base.withRollback(body)
        }
    }

    struct Dropping: ISO.`9075`.`3`.Database {
        let base: SQLite.Database

        struct Connection: ISO.`9075`.`3`.Connection, ~Copyable, ~Escapable {
            let core: SQLite.Connection.Core

            @_lifetime(borrow base)
            init(_ base: borrowing SQLite.Connection) {
                self.core = base.core
            }

            var dialect: SQLite { SQLite() }

            func execute(_ statement: ISO.`9075`.`2`.Rendering) throws(ISO.`9075`.`3`.Error) -> Cardinal {
                try SQLite.Connection(core).execute(statement)
            }

            func fetchAll<Value>(
                _ statement: ISO.`9075`.`2`.Rendering,
                decode: (SQLite.Connection.Row) throws(ISO.`9075`.`3`.Error) -> Value
            ) throws(ISO.`9075`.`3`.Error) -> [Value] {
                Array(try SQLite.Connection(core).fetchAll(statement, decode: decode).dropLast())
            }
        }

        @_disfavoredOverload
        nonisolated(nonsending) func read<Value, Thrown: Swift.Error>(
            _ body: sending (borrowing Connection) throws(Thrown) -> sending Value
        ) async throws(ISO.`9075`.`3`.Failure<Thrown>) -> sending Value {
            try await base.read { (connection: borrowing SQLite.Connection) throws(Thrown) in try body(Connection(connection)) }
        }

        @_disfavoredOverload
        nonisolated(nonsending) func write<Value, Thrown: Swift.Error>(
            _ body: sending (borrowing Connection) throws(Thrown) -> sending Value
        ) async throws(ISO.`9075`.`3`.Failure<Thrown>) -> sending Value {
            try await base.write { (connection: borrowing SQLite.Connection) throws(Thrown) in try body(Connection(connection)) }
        }

        @_disfavoredOverload
        nonisolated(nonsending) func withRollback<Value, Thrown: Swift.Error>(
            _ body: sending (borrowing Connection) throws(Thrown) -> sending Value
        ) async throws(ISO.`9075`.`3`.Failure<Thrown>) -> sending Value {
            try await base.withRollback { (connection: borrowing SQLite.Connection) throws(Thrown) in try body(Connection(connection)) }
        }
    }
#endif
