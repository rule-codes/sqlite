#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Table
    private struct Word: Equatable {
        let id: Int
        var text: String
    }

    private struct Stopped: Swift.Error, Equatable {}

    @Suite(.hang) struct `SQLite.Connection Tests` {
        private static let table = #"CREATE TABLE "word" ("id" INTEGER PRIMARY KEY, "text" TEXT NOT NULL)"#

        private static func database() async throws(ISO.`9075`.`3`.Error) -> SQLite.Database {
            let database = try Scratch.database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(script: Self.table)
                try connection.execute(script: #"INSERT INTO "word" VALUES (1, 'a'), (2, 'b'), (3, 'b')"#)
            }
            return database
        }

        @Test func `an opening database reads, writes and rolls back bodies of any error`() async throws {
            let opening = SQLite.Database.Opening { () async throws(ISO.`9075`.`3`.Error) -> SQLite.Database in
                try await Self.database()
            }
            await #expect {
                try await opening.read { (_: borrowing SQLite.Connection) throws -> Int in throw Stopped() }
            } throws: { error in
                if case .body(let thrown)? = error as? ISO.`9075`.`3`.Failure<any Swift.Error> { thrown is Stopped } else { false }
            }
            try await opening.withRollback { (connection: borrowing SQLite.Connection) throws in
                try connection.execute(script: #"DELETE FROM "word""#)
            }
            let count = try await opening.read { (connection: borrowing SQLite.Connection) throws in
                try Word.fetch.count(connection)
            }
            #expect(count == 3)
        }

        @Test func `a find that finds nothing says so`() async throws {
            let database = try await Self.database()
            await #expect(throws: (any Swift.Error).self) {
                try await database.read { connection throws(ISO.`9075`.`3`.Error) in try Word.find(connection, key: 9) }
            }
        }

        @Test func `rows are grouped into sections`() async throws {
            let database = try await Self.database()
            let sections = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                (
                    try Word.all.sections(connection, by: \.text).map(\.count),
                    try Word.all.sections(connection, by: { $0.text }).map(\.count),
                    try Word.order(by: \.id).sections(connection, by: \.text).map(\.count),
                    try Word.select(\.id).sections(connection, by: { $0.text }).map(\.count),
                    try Word.where { $0.id.eq(1) }.sections(connection, by: \.text).map(\.count)
                )
            }
            #expect(sections.0 == [1, 2])
            #expect(sections.1 == [1, 2])
            #expect(sections.2 == [1, 2])
            #expect(sections.3 == [1, 2])
            #expect(sections.4 == [1])
        }

        @Test func `a vacuum into a folder that is not there fails`() async throws {
            let database = try await Self.database()
            let path = try Scratch.path()
            try await database.vacuum(into: path)
            await #expect(throws: SQLite.Error.self) { try await database.vacuum(into: path) }
        }
    }

    extension `SQLite.Connection Tests` {
        @Test func `a created file is a database that can be opened`() async throws {
            let path = try Scratch.path()
            try SQLite.Connection.create(at: path)
            var configuration = SQLite.Configuration()
            configuration.readonly = true
            let database = try SQLite.Database(path: path, configuration: configuration)
            let count = try await database.read { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in
                try #sql(#"SELECT count(*) FROM "sqlite_schema""#, as: Int.self).fetch.one(connection)
            }
            #expect(count == 0)
        }

        @Test func `a body of its own error type reads and is rolled back with that error type`() async throws {
            let database = try await Self.database()
            #expect(throws: ISO.`9075`.`3`.Failure<Stopped>.self) {
                try database.read { (_: borrowing SQLite.Connection) throws(Stopped) -> Int in throw Stopped() }
            }
            let opening = SQLite.Database.Opening { () async throws(ISO.`9075`.`3`.Error) -> SQLite.Database in database }
            await #expect(throws: ISO.`9075`.`3`.Failure<Stopped>.self) {
                try await opening.withRollback { (_: borrowing SQLite.Connection) throws(Stopped) -> Int in throw Stopped() }
            }
        }

        @Test func `a preparation that fails stops the database from opening`() {
            var configuration = SQLite.Configuration()
            configuration.prepare { _ throws(ISO.`9075`.`3`.Error) in throw .execution("refused") }
            let error = #expect(throws: SQLite.Error.self) { _ = try SQLite.Database(configuration: configuration) }
            #expect(error?.code == .error)
            #expect(error?.message?.contains("refused") == true)
        }

        @Test func `a backup into a database that was opened to be read is refused`() async throws {
            let source = try await Self.database()
            let path = try Scratch.path()
            try SQLite.Connection.create(at: path)
            var configuration = SQLite.Configuration()
            configuration.readonly = true
            let destination = try SQLite.Database(path: path, configuration: configuration)
            let error = await #expect(throws: SQLite.Error.self) { try await source.backup(to: destination) }
            #expect(error?.code == .readonly)
        }

        @Test func `an observer of the configuration hears the statements of the database`() async throws {
            let (heard, continuation) = AsyncStream.makeStream(of: String.self)
            var configuration = SQLite.Configuration()
            configuration.observer = { continuation.yield($0.statement) }
            let database = try SQLite.Database(path: Scratch.path(), configuration: configuration)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(script: #"CREATE TABLE "seen" ("id" INTEGER)"#)
            }
            _ = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"SELECT count(*) FROM "seen""#, as: Int.self).fetch.one(connection)
            }
            continuation.finish()
            var statements: [String] = []
            for await statement in heard { statements.append(statement) }
            #expect(statements.contains { $0.contains("seen") })
        }
    }

    extension `SQLite.Connection Tests` {
        @Test func `commits with an empty list of tables end at once`() async throws {
            let database = try await Self.database()
            var commits = database.commits(to: []).makeAsyncIterator()
            #expect(await commits.next() == nil)
        }
    }
#endif
