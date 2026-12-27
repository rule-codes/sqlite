#if SQL
    import ISO_9075_3
    import SQLite
    import SQLite_SQL
    import SQLite_Test_Support
    import Synchronization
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

    @MainActor
    @Suite(.timeLimit(.minutes(1))) struct `SQLite.Subscription Tests` {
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
