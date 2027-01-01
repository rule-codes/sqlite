#if SQL
    import ISO_9075_3
    import SQLite
    import SQLite_SQL
    import SQLite_Test_Support
    import Synchronization
    import Standard_Library_Extensions_Test_Support
    import Testing

    private func counter(file: Bool = false) async throws(ISO.`9075`.`3`.Error) -> SQLite.Database {
        let database = try Scratch.database(file: file)
        try await database.write { connection throws(ISO.`9075`.`3`.Error) in
            try connection.execute(script: "CREATE TABLE counter (value INTEGER NOT NULL); INSERT INTO counter VALUES (0)")
        }
        return database
    }

    private func value(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Int {
        try Int.row(connection, sql: "SELECT value FROM counter") ?? -1
    }

    private func set(_ database: SQLite.Database, to value: Int) async throws(ISO.`9075`.`3`.Error) {
        try await database.write { connection throws(ISO.`9075`.`3`.Error) in
            try connection.execute(sql: "UPDATE counter SET value = ?", arguments: value)
        }
    }

    private final class Ending: Sendable {
        // SAFETY: the task is set once by the test and cancelled from a followed read's body on the writer; no await inside.
        private let task = Mutex<Task<[Int], any Swift.Error>?>(nil)

        func ends(_ task: Task<[Int], any Swift.Error>) { self.task.withLock { $0 = task } }

        func end() { task.withLock { $0 }?.cancel() }
    }

    private final class Reads: Sendable {
        private let reads = Atomic<Int>(0)

        var count: Int { reads.load(ordering: .relaxed) }

        func read(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Int {
            reads.add(1, ordering: .relaxed)
            return try value(connection)
        }
    }

    @MainActor
    @Suite(.hang) struct `SQLite.Subscription Tests` {
        private static func values(_ answers: SQLite.Follow.Read<Int>) -> Task<[Int], any Swift.Error> {
            Task.immediate { @MainActor in
                var values: [Int] = []
                for try await answer in answers { values.append(answer) }
                return values
            }
        }

        @Test func `a listener that its own read cancels hears nothing more, and holds no write back`() async throws {
            let database = try await counter()
            let ending = Ending()
            let answers = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in
                let now = try value(connection)
                if now == 2 { ending.end() }
                return now
            }
            let listening = Self.values(answers)
            ending.ends(listening)
            for number in 1...3 { try await set(database, to: number) }
            #expect(try await listening.value == [0, 1])
        }

        @Test func `a listener cancelled between the commit and its answer hears nothing more, and holds no write back`() async throws {
            let database = try await counter()
            let ending = Ending()
            let first = Self.values(try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) })
            ending.ends(first)
            let second = Self.values(
                try await database.observe { connection throws(ISO.`9075`.`3`.Error) in
                    let now = try value(connection)
                    if now == 2 { ending.end() }
                    return now
                }
            )
            for number in 1...3 { try await set(database, to: number) }
            #expect(try await first.value == [0, 1])
            second.cancel()
            #expect(try await second.value == [0, 1, 2, 3])
        }

        @Test func `a listener cancelled while another's own loop writes hears nothing more`() async throws {
            let database = try await counter()
            let ending = Ending()
            let waiting = Self.values(try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) })
            ending.ends(waiting)
            let writing = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in
                let now = try value(connection)
                if now == 1 { ending.end() }
                return now
            }
            for try await answer in writing {
                if answer == 1 { break }
                try await set(database, to: 1)
            }
            #expect(try await waiting.value == [0])
        }

        @Test func `a listener that leaves its loop holds no write back that waited for it`() async throws {
            let database = try await counter()
            let (gate, open) = AsyncStream<Void>.makeStream()
            let leaving = Self.leaving(try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }, at: gate)
            try await set(database, to: 1)
            let writing = Task.immediate { @MainActor in try await set(database, to: 2) }
            open.yield()
            #expect(try await leaving.value == 1)
            try await writing.value
        }

        private static func leaving(_ answers: SQLite.Follow.Read<Int>, at gate: AsyncStream<Void>) -> Task<Int, any Swift.Error> {
            Task.immediate { @MainActor in
                for try await answer in answers where answer == 1 {
                    for await _ in gate { return answer }
                }
                return -1
            }
        }

        @Test func `a followed read that is let go frees what its body holds`() async throws {
            let database = try await counter()
            weak var released: Reads?
            do {
                let reads = Reads()
                released = reads
                _ = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try reads.read(connection) }
            }
            #expect(released == nil)
        }

        @Test func `a cancelled listener's read is not read again while its sequence is kept`() async throws {
            let database = try await counter()
            let reads = Reads()
            let answers = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try reads.read(connection) }
            let listening = Self.values(answers)
            listening.cancel()
            _ = try await listening.value
            try await set(database, to: 1)
            #expect(reads.count == 1)
            withExtendedLifetime(answers) {}
        }

        @Test func `a read that failed is read again when a table changes that it read before it failed`() async throws {
            let database = try await counter()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "CREATE TABLE item (id INTEGER PRIMARY KEY)")
            }
            let answers = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in
                guard try value(connection) > 0 else { return 0 }
                let count = try Int.row(connection, sql: "SELECT count(*) FROM item") ?? 0
                guard count > 0 else { throw .execution("no item") }
                return count
            }
            try await set(database, to: 1)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in try connection.execute(sql: "INSERT INTO item DEFAULT VALUES") }
            var iterator = answers.makeAsyncIterator()
            #expect(try await iterator.next() == 1)
        }

        @Test func `the commits to a table are told, and no other's`() async throws {
            let database = try await counter()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "CREATE TABLE item (id INTEGER PRIMARY KEY)")
            }
            let commits = database.commits(to: ["counter"])
            try await set(database, to: 1)
            for await _ in commits { break }
            for _ in 0..<2 {
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in try connection.execute(sql: "INSERT INTO item DEFAULT VALUES") }
            }
            let waiting = Task.immediate { @MainActor in
                for await _ in commits { return true }
                return false
            }
            waiting.cancel()
            #expect(await waiting.value == false)
        }

        @Test func `a write from a listener's own loop reaches a listener that waits`() async throws {
            let database = try await counter()
            let waiting = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
            let writing = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
            let heard = Task.immediate { @MainActor in
                var values: [Int] = []
                for try await answer in waiting {
                    values.append(answer)
                    if answer == 3 { break }
                }
                return values
            }
            for try await answer in writing {
                if answer == 3 { break }
                try await set(database, to: answer + 1)
            }
            let values = try await heard.value
            #expect(values.first == 0)
            #expect(values.last == 3)
            #expect(values == values.sorted())
        }
    }
#endif
