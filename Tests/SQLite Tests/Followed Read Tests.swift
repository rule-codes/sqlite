#if SQL
    import ISO_9075_3
    import SQLite
    import SQLite_SQL
    import SQLite_Test_Support
    import Standard_Library_Extensions_Test_Support
    import Testing

    private func counters(file: Bool) async throws(ISO.`9075`.`3`.Error) -> SQLite.Database {
        let database = try Scratch.database(file: file)
        try await database.write { connection throws(ISO.`9075`.`3`.Error) in
            try connection.execute(script: "CREATE TABLE counter (id INTEGER PRIMARY KEY, value INTEGER NOT NULL); INSERT INTO counter VALUES (1, 0); CREATE TABLE other (id INTEGER PRIMARY KEY)")
        }
        return database
    }

    private func value(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Int {
        try Int.row(connection, sql: "SELECT value FROM counter WHERE id = 1") ?? -1
    }

    private func set(_ database: SQLite.Database, to value: Int) async throws(ISO.`9075`.`3`.Error) {
        try await database.write { connection throws(ISO.`9075`.`3`.Error) in
            try connection.execute(sql: "UPDATE counter SET value = ? WHERE id = 1", arguments: value)
        }
    }

    @MainActor
    private final class Seen {
        private(set) var values: [Int] = []
        private let appended: AsyncStream<Void>
        private let signal: AsyncStream<Void>.Continuation

        init() {
            (appended, signal) = AsyncStream.makeStream()
        }

        var last: Int { values.last ?? -1 }

        func append(_ value: Int) {
            values.append(value)
            signal.yield()
        }

        func clear() {
            values = []
        }

        func wait(until condition: ([Int]) -> Bool) async {
            if condition(values) { return }
            for await _ in appended where condition(values) { return }
        }
    }

    private func breaks(_ database: SQLite.Database, _ listeners: [Listener], writes: Int) async throws(ISO.`9075`.`3`.Error) -> Int {
        var breaks = 0
        for number in 1...writes {
            try await set(database, to: number)
            for listener in listeners where await listener.last != number { breaks += 1 }
        }
        return breaks
    }

    @MainActor
    private func jumbled(_ database: SQLite.Database, _ seen: Seen, labels: [Int], writes: Int) async throws(ISO.`9075`.`3`.Error) -> Int {
        var jumbled = 0
        for number in 1...writes {
            seen.clear()
            try await set(database, to: number)
            if seen.values != labels { jumbled += 1 }
        }
        return jumbled
    }

    private actor Listener {
        var last = -1
        var count = 0

        func listen(to database: SQLite.Database, started: AsyncStream<Void>.Continuation) async throws(ISO.`9075`.`3`.Error) {
            let answers = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
            for try await answer in answers {
                last = answer
                count += 1
                if count == 1 { started.yield() }
            }
        }
    }

    @Suite struct `Observation Tests` {
        @Suite(.hang) struct Integration {}
    }

    extension `Observation Tests`.Integration {
        @Test(arguments: [true, false]) @MainActor
        func `observe returns with the current answer as its first element`(file: Bool) async throws {
            let database = try await counters(file: file)
            try await set(database, to: 7)
            let answers = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
            var iterator = answers.makeAsyncIterator()
            #expect(try await iterator.next() == 7)
        }

        @Test(arguments: [true, false]) @MainActor
        func `when a write returns, a listener on the main actor has handled its answer`(file: Bool) async throws {
            let database = try await counters(file: file)
            let seen = Seen()
            let answers = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
            let listening = Task { @MainActor in
                for try await answer in answers { seen.append(answer) }
            }
            await seen.wait { !$0.isEmpty }
            let written = Array(1...500)
            for number in written {
                try await set(database, to: number)
                #expect(seen.last == number)
            }
            listening.cancel()
            #expect(seen.values == [0] + written)
        }

        @Test func `when a write returns, listeners on three actors have handled its answer, from writers on no actor`() async throws {
            let database = try await counters(file: true)
            let listeners = [Listener(), Listener(), Listener()]
            let (started, signal) = AsyncStream<Void>.makeStream()
            let tasks = listeners.map { listener in Task { try await listener.listen(to: database, started: signal) } }
            var ready = 0
            for await _ in started {
                ready += 1
                if ready == listeners.count { break }
            }
            #expect(try await breaks(database, listeners, writes: 300) == 0)
            for task in tasks { task.cancel() }
        }

        @Test @MainActor func `a write that leaves the answer equal yields nothing`() async throws {
            let database = try await counters(file: false)
            let seen = Seen()
            let answers = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
            let listening = Task { @MainActor in
                for try await answer in answers { seen.append(answer) }
            }
            await seen.wait { !$0.isEmpty }
            try await set(database, to: 1)
            try await set(database, to: 1)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in try connection.execute(sql: "INSERT INTO other DEFAULT VALUES") }
            try await set(database, to: 2)
            listening.cancel()
            #expect(seen.values == [0, 1, 2])
        }

        @Test @MainActor func `a write that rolls back yields nothing`() async throws {
            let database = try await counters(file: true)
            let seen = Seen()
            let answers = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
            let listening = Task { @MainActor in
                for try await answer in answers { seen.append(answer) }
            }
            await seen.wait { !$0.isEmpty }
            try await set(database, to: 1)
            _ = try await database.withRollback { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "UPDATE counter SET value = 99 WHERE id = 1")
            }
            try await set(database, to: 2)
            listening.cancel()
            #expect(seen.values == [0, 1, 2])
        }

        @Test @MainActor func `a write waits for a listener whose body has suspended, and gets the latest answer to it`() async throws {
            let database = try await counters(file: true)
            let seen = Seen()
            let (gate, open) = AsyncStream<Void>.makeStream()
            let answers = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
            let listening = Task { @MainActor in
                for try await answer in answers {
                    seen.append(answer)
                    if answer == 0 { for await _ in gate { break } }
                }
            }
            await seen.wait { !$0.isEmpty }
            let writing = Task { @MainActor in
                try await set(database, to: 1)
                try await set(database, to: 2)
                return seen.last
            }
            // swift-linter:disable:next task sleep
            // REASON: nothing is awaited here; the yields give a write that does not wait for the listener the chance to return.
            for _ in 0..<200 { await Task.yield() }
            #expect(seen.values == [0])
            open.yield()
            #expect(try await writing.value == 2)
            listening.cancel()
            #expect(seen.values.last == 2)
        }

        @Test @MainActor func `a write from inside a listener's loop body returns, also when two listeners write in reaction to each other`() async throws {
            let database = try await counters(file: true)
            let first = Seen()
            let second = Seen()
            let one = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
            let two = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
            let reacting = [
                Task { @MainActor in
                    for try await answer in one {
                        first.append(answer)
                        if answer < 20 { try await set(database, to: answer + 1) }
                    }
                },
                Task { @MainActor in
                    for try await answer in two {
                        second.append(answer)
                        if answer < 20 { try await set(database, to: answer + 1) }
                    }
                },
            ]
            await first.wait { ($0.last ?? -1) >= 20 }
            await second.wait { ($0.last ?? -1) >= 20 }
            for task in reacting { task.cancel() }
            #expect(first.values == first.values.sorted())
            #expect(second.values == second.values.sorted())
        }

        @Test @MainActor
        func `a sequence that is kept but not pulled does not hold a write back, and gives the latest answer once pulled`() async throws {
            let database = try await counters(file: true)
            let answers = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
            try await set(database, to: 1)
            try await set(database, to: 2)
            var iterator = answers.makeAsyncIterator()
            #expect(try await iterator.next() == 2)
        }

        @Test @MainActor func `a cancelled listener and a listener that is gone do not hold a write back`() async throws {
            let database = try await counters(file: true)
            let (gate, _) = AsyncStream<Void>.makeStream()
            let answers = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
            let entered = Seen()
            let listening = Task { @MainActor in
                for try await answer in answers {
                    entered.append(answer)
                    for await _ in gate {}
                }
            }
            await entered.wait { !$0.isEmpty }
            let writing = Task { @MainActor in try await set(database, to: 1) }
            // swift-linter:disable:next task sleep
            // REASON: nothing is awaited here; the yields let the write reach the listener before the listener is cancelled.
            for _ in 0..<100 { await Task.yield() }
            listening.cancel()
            try await writing.value

            do {
                let gone = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
                _ = gone
            }
            try await set(database, to: 2)
        }

        @Test @MainActor func `a failing first read is thrown by observe, and a read that fails later ends the sequence with its error`() async throws {
            let database = try await counters(file: false)
            await #expect(throws: ISO.`9075`.`3`.Error.self) {
                _ = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in
                    try Int.row(connection, sql: "SELECT value FROM missing")
                }
            }
            let answers = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
            var iterator = answers.makeAsyncIterator()
            #expect(try await iterator.next() == 0)
            let dropping = Task { @MainActor in
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in try connection.execute(script: "DROP TABLE counter") }
            }
            await #expect(throws: ISO.`9075`.`3`.Error.self) { _ = try await iterator.next() }
            try await dropping.value
            #expect(try await iterator.next() == nil)
        }

        @Test @MainActor func `a followed read cannot write`() async throws {
            let database = try await counters(file: true)
            let answers = try await database.observe { connection throws(ISO.`9075`.`3`.Error) -> Int in
                let now = try value(connection)
                if now > 0 { try connection.execute(sql: "INSERT INTO other DEFAULT VALUES") }
                return now
            }
            var iterator = answers.makeAsyncIterator()
            #expect(try await iterator.next() == 0)
            let writing = Task { @MainActor in try await set(database, to: 1) }
            let error = await #expect(throws: ISO.`9075`.`3`.Error.self) { _ = try await iterator.next() }
            #expect(error.flatMap(SQLite.Error.Code.init).map(SQLite.Error.Code.init(primary:)) == .readonly)
            try await writing.value
        }

        @Test @MainActor func `listeners on one actor handle a write in the order they registered`() async throws {
            let database = try await counters(file: true)
            let seen = Seen()
            var listening: [Task<Void, any Swift.Error>] = []
            let labels = Array(1...10)
            for label in labels {
                let answers = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
                listening.append(Task.immediate { @MainActor in for try await _ in answers { seen.append(label) } })
            }
            #expect(seen.values == labels)
            #expect(try await jumbled(database, seen, labels: labels, writes: 200) == 0)
            for task in listening { task.cancel() }
        }

        @Test @MainActor func `a listener whose body has suspended does not hold back a later listener on its actor`() async throws {
            let database = try await counters(file: true)
            let first = Seen()
            let second = Seen()
            let (gate, open) = AsyncStream<Void>.makeStream()
            let one = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
            let two = try await database.observe { connection throws(ISO.`9075`.`3`.Error) in try value(connection) }
            let listening = [
                Task.immediate { @MainActor in
                    for try await answer in one {
                        first.append(answer)
                        if answer == 1 { for await _ in gate { break } }
                    }
                },
                Task.immediate { @MainActor in
                    for try await answer in two {
                        second.append(answer)
                        if answer == 2 { open.yield() }
                    }
                },
            ]
            try await set(database, to: 1)
            try await set(database, to: 2)
            #expect(first.values == [0, 1, 2])
            #expect(second.values == [0, 1, 2])
            for task in listening { task.cancel() }
        }
    }
#endif
