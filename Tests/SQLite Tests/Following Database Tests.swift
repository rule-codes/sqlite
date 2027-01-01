#if SQL
    import Cardinal
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Standard_Library_Extensions_Test_Support
    import Testing

    @MainActor
    private final class Handled {
        var values: [Int] = []
    }

    private func prepare<Database: SQL.Follow.Database>(_ database: Database) async throws(ISO.`9075`.`3`.Error) {
        _ = try await database.execute("CREATE TABLE counter (id INTEGER PRIMARY KEY, value INTEGER NOT NULL)")
        _ = try await database.execute("INSERT INTO counter VALUES (1, 0)")
        _ = try await database.execute("CREATE TABLE other (id INTEGER PRIMARY KEY)")
    }

    private func value<Connection: ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable>(
        _ connection: borrowing Connection
    ) throws(ISO.`9075`.`3`.Error) -> Int {
        try #sql("SELECT value FROM counter WHERE id = 1", as: Int.self).fetch.one(connection) ?? -1
    }

    @MainActor
    private func follow<Database: SQL.Follow.Database>(
        _ database: Database
    ) async throws(ISO.`9075`.`3`.Error) -> SQL.Follow.Read<Int> {
        try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
    }

    @MainActor
    @Suite(.hang) struct `Following Tests` {
        @Suite struct Integration {}
    }

    @MainActor
    extension `Following Tests`.Integration {
        @Test func `a write whose task is cancelled after it commits still brings its followers the answer`() async throws {
            let database = try SQLite.Database()
            try await prepare(database)
            var answers = try await follow(database).makeAsyncIterator()
            #expect(try await answers.next() == 0)
            let writing = Task {
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    let _: Cardinal = try connection.execute("UPDATE counter SET value = 3")
                    unsafe withUnsafeCurrentTask { task in unsafe task?.cancel() }
                }
            }
            #expect(try await answers.next() == 3)
            _ = await writing.result
        }

        @Test(arguments: [true, false])
        func `the first element is the answer when the read was followed`(file: Bool) async throws {
            let database = try file ? SQLite.Database(path: Scratch.path()) : SQLite.Database()
            try await prepare(database)
            _ = try await database.execute("UPDATE counter SET value = 7")
            var answers = try await follow(database).makeAsyncIterator()
            #expect(try await answers.next() == 7)
        }

        @Test(arguments: [true, false])
        func `when a write returns, the listener has handled its answer`(file: Bool) async throws {
            let database = try file ? SQLite.Database(path: Scratch.path()) : SQLite.Database()
            try await prepare(database)
            let handled = Handled()
            let answers = try await follow(database)
            let (first, signal) = AsyncStream<Void>.makeStream()
            let listening = Task {
                for try await answer in answers {
                    handled.values.append(answer)
                    signal.yield()
                }
            }
            for await _ in first { break }
            let written = Array(1...200)
            for number in written {
                _ = try await database.execute("UPDATE counter SET value = \(number)")
                #expect(handled.values.last == number)
            }
            listening.cancel()
            #expect(handled.values == [0] + written)
        }

        @Test func `a commit that leaves the answer equal yields nothing`() async throws {
            let database = try SQLite.Database()
            try await prepare(database)
            var answers = try await follow(database).makeAsyncIterator()
            #expect(try await answers.next() == 0)
            _ = try await database.execute("INSERT INTO other VALUES (1)")
            _ = try await database.execute("UPDATE counter SET value = 3")
            #expect(try await answers.next() == 3)
        }

        @Test func `a failing first read is thrown`() async throws {
            let database = try SQLite.Database()
            await #expect(throws: ISO.`9075`.`3`.Error.self) { _ = try await follow(database) }
        }
    }
#endif
