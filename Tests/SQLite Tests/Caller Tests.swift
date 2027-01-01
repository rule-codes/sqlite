#if SQL
    import Foundation
    import ISO_9075_3
    import Path
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import SQLite_Test_Support
    import Synchronization
    import Standard_Library_Extensions_Test_Support
    import Testing

    private struct Refused: Swift.Error, Equatable {}

    private func isRefusedBody(_ error: any Swift.Error) -> Bool {
        if case .body(let thrown)? = error as? ISO.`9075`.`3`.Failure<any Swift.Error> { thrown is Refused } else { false }
    }

    private func items(in database: SQLite.Database) async throws(ISO.`9075`.`3`.Error) -> SQLite.Database {
        try await database.write { connection throws(ISO.`9075`.`3`.Error) in
            try connection.execute(script: "CREATE TABLE item (id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE); CREATE TABLE other (id INTEGER PRIMARY KEY)")
        }
        return database
    }

    private func names(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> [String] {
        try String.rows(connection, sql: "SELECT name FROM item ORDER BY name")
    }

    private func namesNow(_ database: SQLite.Database) throws(ISO.`9075`.`3`.Error) -> [String] {
        try database.read { connection throws(ISO.`9075`.`3`.Error) in try names(connection) }
    }

    private func reopen(at path: Path::Path, rounds: Int) async throws(ISO.`9075`.`3`.Error) {
        for round in 0..<rounds {
            let database = try Scratch.database(at: path)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "CREATE TABLE IF NOT EXISTS item (id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE)")
                try connection.execute(sql: "INSERT INTO item (name) VALUES (?)", arguments: "\(round)")
            }
            _ = try await database.read { connection throws(ISO.`9075`.`3`.Error) in try names(connection) }
            _ = try namesNow(database)
            database.close()
        }
    }

    private func add(_ name: String, to database: SQLite.Database) async throws(ISO.`9075`.`3`.Error) {
        try await database.write { connection throws(ISO.`9075`.`3`.Error) in
            try connection.execute(sql: "INSERT INTO item (name) VALUES (?)", arguments: name)
        }
    }

    @Suite(.hang) struct `Caller Tests` {
        @Suite struct Integration {}
    }

    extension `Caller Tests`.Integration {
        @Test func `a body that throws any error has it thrown as the failure of the body`() async throws {
            let database = try await items(in: SQLite.Database())
            await #expect {
                try await database.read { _ in throw Refused() }
            } throws: { error in
                isRefusedBody(error)
            }
            await #expect {
                try await database.write { connection in
                    try connection.execute(sql: "INSERT INTO item (name) VALUES ('a')")
                    throw Refused()
                }
            } throws: { error in
                isRefusedBody(error)
            }
            await #expect {
                try await database.withRollback { _ in throw Refused() }
            } throws: { error in
                isRefusedBody(error)
            }
            await #expect {
                try await database.write(transaction: .omitted) { _ in throw Refused() }
            } throws: { error in
                isRefusedBody(error)
            }
            #expect(try await database.read { connection in try names(connection) }.isEmpty)
        }

        @Test func `a synchronous read with a body that throws any error has it thrown as the failure of the body`() throws {
            let database = try SQLite.Database()
            #expect {
                try database.read { _ in throw Refused() }
            } throws: { error in
                isRefusedBody(error)
            }
        }

        @Test func `the database's error under a body that throws any error is thrown as the failure of the body`() async throws {
            let database = try await items(in: SQLite.Database())
            try await add("a", to: database)
            await #expect {
                try await database.write { (connection: borrowing SQLite.Connection) throws in
                    try connection.execute(sql: "INSERT INTO item (name) VALUES ('a')")
                }
            } throws: { error in
                if case .body(let thrown)? = error as? ISO.`9075`.`3`.Failure<any Swift.Error> { thrown is ISO.`9075`.`3`.Error } else { false }
            }
        }

        @Test func `a body with a typed error still says whether the body or the database failed`() async throws {
            let database = try SQLite.Database()
            do throws(ISO.`9075`.`3`.Failure<Refused>) {
                try await database.write { (_: borrowing SQLite.Connection) throws(Refused) in throw Refused() }
                Issue.record("the write did not throw")
            } catch {
                #expect(error == .body(Refused()))
            }
        }

        private enum Choice: Swift.Error, Equatable {
            case first(String)
            case second(String)
        }

        @Test func `a body literal typed with an enum error gets the typed overloads`() async throws {
            let database = try SQLite.Database()
            do throws(ISO.`9075`.`3`.Failure<Choice>) {
                _ = try await database.read { (_: borrowing SQLite.Connection) throws(Choice) -> Int in throw .first("a") }
                Issue.record("the read did not throw")
            } catch {
                #expect(error == .body(.first("a")))
            }
            do throws(ISO.`9075`.`3`.Failure<Choice>) {
                _ = try await database.write { (_: borrowing SQLite.Connection) throws(Choice) -> Int in throw .second("b") }
                Issue.record("the write did not throw")
            } catch {
                #expect(error == .body(.second("b")))
            }
            await #expect(throws: ISO.`9075`.`3`.Failure<Choice>.body(.first("c"))) {
                _ = try await database.write { (_: borrowing SQLite.Connection) throws(Choice) -> Int in throw .first("c") }
            }
        }

        @Test func `asynchronous code that reads with the database's error awaits the read`() async throws {
            let database = try await items(in: SQLite.Database(path: Scratch.path()))
            try await add("a", to: database)
            let read = try await database.read { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in
                try names(connection)
            }
            #expect(read == ["a"])
        }
    }

    extension `Caller Tests`.Integration {
        @Test func `a database that is still opening answers once it is open`() async throws {
            let path = try Scratch.path()
            let opening = SQLite.Database.Opening { () async throws(ISO.`9075`.`3`.Error) -> SQLite.Database in
                let database: SQLite.Database
                do throws(SQLite.Error) { database = try SQLite.Database(path: path) } catch { throw ISO.`9075`.`3`.Error(error) }
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try connection.execute(sql: "CREATE TABLE item (id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE)")
                }
                return database
            }
            try await opening.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "INSERT INTO item (name) VALUES ('a')")
            }
            #expect(try await opening.read { connection throws(ISO.`9075`.`3`.Error) in try names(connection) } == ["a"])
            await #expect {
                try await opening.write { _ in throw Refused() }
            } throws: { error in
                isRefusedBody(error)
            }
            var answers = opening.following { connection throws(ISO.`9075`.`3`.Error) in try names(connection) }.makeAsyncIterator()
            #expect(try await answers.next() == ["a"])
            try await add("b", to: try await opening.database)
            #expect(try await answers.next() == ["a", "b"])
        }

        private static func readNow(_ opening: SQLite.Database.Opening) throws(ISO.`9075`.`3`.Error) -> [String] {
            try opening.read { connection throws(ISO.`9075`.`3`.Error) in try names(connection) }
        }

        private static func refuseNow(_ opening: SQLite.Database.Opening) throws(ISO.`9075`.`3`.Failure<Refused>) {
            try opening.read { (_: borrowing SQLite.Connection) throws(Refused) in throw Refused() }
        }

        @Test func `a database already open is read at once, changed and altered as the database itself`() async throws {
            let database = try await items(in: SQLite.Database())
            let opening = SQLite.Database.Opening(database)
            var commits = opening.commits(to: ["item"]).makeAsyncIterator()
            try await opening.write(transaction: .opened) { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "INSERT INTO item (name) VALUES ('a')")
            }
            #expect(await commits.next() != nil)
            #expect(try Self.readNow(opening) == ["a"])
            #expect(throws: ISO.`9075`.`3`.Failure<Refused>.self) { try Self.refuseNow(opening) }
            await #expect(throws: ISO.`9075`.`3`.Failure<Refused>.self) {
                try await opening.write(transaction: .omitted) { (_: borrowing SQLite.Connection) throws(Refused) in throw Refused() }
            }
            let given = try await opening.write(transaction: .opened) { (_: borrowing SQLite.Connection) throws(Refused) in 7 }
            #expect(given == 7)
            let enforced = try await opening.alter { connection throws(ISO.`9075`.`3`.Error) in
                try Int.row(connection, sql: "PRAGMA foreign_keys")
            }
            #expect(enforced == 0)
        }

        @Test func `a read that cannot wait throws while the database is still opening`() async throws {
            let database = try await items(in: SQLite.Database())
            let (gate, end) = AsyncStream<Void>.makeStream()
            let opening = SQLite.Database.Opening { () async throws(ISO.`9075`.`3`.Error) -> SQLite.Database in
                for await _ in gate {}
                return database
            }
            let still = ISO.`9075`.`3`.Error.connection("The database is still opening. Await the read, or read once it is open.")
            #expect(throws: still) { try Self.readNow(opening) }
            let refused = #expect(throws: ISO.`9075`.`3`.Failure<Refused>.self) { try Self.refuseNow(opening) }
            if case .database(still)? = refused {} else { Issue.record("expected the database's error, got \(String(describing: refused))") }
            end.finish()
            #expect(try await opening.read { connection throws(ISO.`9075`.`3`.Error) in try names(connection) } == [])
        }

        @Test func `a database that could not open fails every call with the error of its opening`() async throws {
            let failure = ISO.`9075`.`3`.Error.connection("no store")
            let opening = SQLite.Database.Opening { () async throws(ISO.`9075`.`3`.Error) -> SQLite.Database in throw failure }
            await #expect(throws: failure) {
                try await opening.read { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in 1 }
            }
            await #expect(throws: failure) { try await opening.write { _ in 1 } }
            await #expect(throws: failure) {
                for try await _ in opening.following({ (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in 1 }) {}
            }
            for await _ in opening.commits() { Issue.record("a commit of a database that never opened") }
        }
    }

    extension `Caller Tests`.Integration {
        @Test func `a followed stream gives the answer now and after each commit that changes it`() async throws {
            let database = try await items(in: SQLite.Database())
            var answers = database.following { connection throws(ISO.`9075`.`3`.Error) in try names(connection) }.makeAsyncIterator()
            #expect(try await answers.next() == [])
            try await add("a", to: database)
            #expect(try await answers.next() == ["a"])
            try await add("b", to: database)
            #expect(try await answers.next() == ["a", "b"])
        }

        @Test func `a followed stream ends with the error its body threw, as it threw it`() async throws {
            let database = try await items(in: SQLite.Database())
            var answers = database.following { connection in
                let read = try names(connection)
                if read.count > 1 { throw Refused() }
                return read
            }.makeAsyncIterator()
            #expect(try await answers.next() == [])
            try await add("a", to: database)
            #expect(try await answers.next() == ["a"])
            try await add("b", to: database)
            await #expect(throws: Refused()) { _ = try await answers.next() }
        }

        @Test func `commits to named tables give one element for each write to them and none for another table`() async throws {
            let database = try await items(in: SQLite.Database(path: Scratch.path()))
            var commits = database.commits(to: ["item"]).makeAsyncIterator()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "INSERT INTO other DEFAULT VALUES")
            }
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in _ = try names(connection) }
            try await add("a", to: database)
            #expect(await commits.next() != nil)
            let waiting = Task { () -> Bool in
                var commits = commits
                return await commits.next() != nil
            }
            try await add("b", to: database)
            #expect(await waiting.value)
        }

        @Test func `commits with no table named give an element for a write to any table, and for the schema`() async throws {
            let database = try await items(in: SQLite.Database())
            var commits = database.commits().makeAsyncIterator()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "INSERT INTO other DEFAULT VALUES")
            }
            #expect(await commits.next() != nil)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "CREATE TABLE third (id INTEGER PRIMARY KEY)")
            }
            #expect(await commits.next() != nil)
        }
    }

    extension `Caller Tests`.Integration {
        @Test func `the trace names each statement, the driver's transactions among them, on the thread that runs it`() async throws {
            // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
            let seen = Mutex<[String]>([])
            // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
            let main = Mutex<[Bool]>([])
            var configuration = SQLite.Configuration()
            configuration.trace = { statement in
                seen.withLock { $0.append(statement) }
                main.withLock { $0.append(Thread.isMainThread) }
            }
            let database = try SQLite.Database(configuration: configuration)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "CREATE TABLE item (id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE)")
            }
            seen.withLock { $0 = [] }
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "INSERT INTO item (name) VALUES (?)", arguments: "a")
                try connection.execute(sql: "INSERT INTO item (name) VALUES (?)", arguments: "b")
            }
            #expect(
                seen.withLock { $0 } == [
                    "BEGIN IMMEDIATE TRANSACTION",
                    "INSERT INTO item (name) VALUES (?)",
                    "INSERT INTO item (name) VALUES (?)",
                    "COMMIT TRANSACTION",
                ]
            )
            #expect(main.withLock { $0 }.allSatisfy { !$0 })
        }
    }

    extension `Caller Tests`.Integration {
        @Test func `the path of a database in memory gives one database, not one for each connection`() async throws {
            let database = try await items(in: SQLite.Database(path: ":memory:"))
            try await add("a", to: database)
            #expect(try await database.read { connection throws(ISO.`9075`.`3`.Error) in try names(connection) } == ["a"])
            #expect(try namesNow(database) == ["a"])
        }

        @Test func `a file opens again while a database that was let go is still closing`() async throws {
            let path = try Scratch.path()
            var written: [String] = []
            for name in (0..<40).map(String.init) {
                let database = try SQLite.Database(path: path)
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try connection.execute(sql: "CREATE TABLE IF NOT EXISTS item (id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE)")
                    try connection.execute(sql: "INSERT INTO item (name) VALUES (?)", arguments: name)
                }
                written.append(name)
                var answers = database.following { connection throws(ISO.`9075`.`3`.Error) in try names(connection) }.makeAsyncIterator()
                #expect(try await answers.next() == written.sorted())
            }
        }

        @Test func `a file opens again right after its database closed`() async throws {
            try await reopen(at: try Scratch.path(), rounds: 40)
        }
    }

    extension `Caller Tests`.Integration {
        @Test func `a statement's rows are kept, each column by name`() async throws {
            let database = try await items(in: SQLite.Database())
            try await add("a", to: database)
            let rows = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql("SELECT id, name FROM item", as: Void.self).fetch.rows(connection)
            }
            #expect(try rows.map { try $0.value(named: "name") } == [.text("a")])
        }
    }
#endif
