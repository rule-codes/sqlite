#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Synchronization
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Table
    private struct Reading {
        let name: String
        let amount: Int
        let group: Int
    }

    @DatabaseFunction
    private func tally(_ values: some Swift.Sequence<Int>) -> Int {
        values.reduce(0, +)
    }

    private enum Callback: Swift.CaseIterable, Sendable {
        case step, add, remove, value
    }

    private struct Refused: Swift.Error {
        let callback: Callback
    }

    private final class Ledger: Sendable {
        let states = Atomic<Int>(0)
        let freed = Atomic<Int>(0)
    }

    private final class Token {
        let ledger: Ledger
        init(_ ledger: Ledger) {
            self.ledger = ledger
            ledger.states.add(1, ordering: .relaxed)
        }
        deinit { ledger.freed.add(1, ordering: .relaxed) }
    }

    private struct Sum: SQLite.Function.Window {
        typealias Input = Int
        typealias Output = Int

        var ledger = Ledger()
        var refuses: Callback?

        var name: String { "sumint" }
        var argumentCount: Int? { 1 }
        var isDeterministic: Bool { true }

        func step(_ decoder: inout some SQL.Query.Decoder) throws(ISO.`9075`.`2`.Value.Failure) -> Int {
            try refuse(.step)
            do throws(SQL.Query.Decoding.Error) {
                return try decoder.decode(Int.self) ?? 0
            } catch {
                throw ISO.`9075`.`2`.Value.Failure(error)
            }
        }

        var initial: (total: Int, token: Token) { (0, Token(ledger)) }

        func add(_ element: Int, to state: inout (total: Int, token: Token)) throws(ISO.`9075`.`2`.Value.Failure) {
            try refuse(.add)
            state.total += element
        }

        func remove(_ element: Int, from state: inout (total: Int, token: Token)) throws(ISO.`9075`.`2`.Value.Failure) {
            try refuse(.remove)
            state.total -= element
        }

        func value(of state: (total: Int, token: Token)) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
            try refuse(.value)
            return .int(Int64(state.total))
        }

        private func refuse(_ callback: Callback) throws(ISO.`9075`.`2`.Value.Failure) {
            if refuses == callback { throw ISO.`9075`.`2`.Value.Failure(Refused(callback: callback)) }
        }
    }

    private func readings(
        registering register: @escaping @Sendable (borrowing SQLite.Connection) -> Void
    ) async throws(ISO.`9075`.`3`.Error) -> SQLite.Database {
        var configuration = SQLite.Configuration()
        configuration.prepare { connection throws(ISO.`9075`.`3`.Error) in register(connection) }
        let database = try Scratch.database(configuration: configuration)
        try await database.write { connection throws(ISO.`9075`.`3`.Error) in
            try #sql(#"CREATE TABLE "reading" ("name" TEXT NOT NULL, "amount" INTEGER NOT NULL, "group" INTEGER NOT NULL)"#)
                .execute(connection)
            try #sql(#"INSERT INTO "reading" VALUES ('a', 4, 1), ('b', 5, 1), ('c', 3, 1), ('d', 8, 2), ('e', 1, 2)"#)
                .execute(connection)
        }
        return database
    }

    private func around(_ function: Sum, in database: SQLite.Database) async throws(ISO.`9075`.`3`.Error) -> [Int] {
        try await database.read { connection throws(ISO.`9075`.`3`.Error) in
            try Reading
                .select { reading in
                    SQL.Window.Function(aggregate: function(reading.amount, duplicates: .kept)).over {
                        $0.order(by: reading.name).rows(between: .preceding(1), and: .following(1))
                    }
                }
                .order { $0.name }
                .fetch.all(connection)
        }
    }

    @Suite(.hang) struct `Window Function Tests` {
        @Test func `the sum over three rows is what SQLite's documentation states`() async throws {
            let sum = Sum()
            let database = try await readings { $0.add(function: sum) }
            #expect(try await around(sum, in: database) == [9, 12, 16, 12, 9])
        }

        @Test func `a window function is registered until it is removed`() async throws {
            let sum = Sum()
            let database = try await readings { $0.add(function: sum) }
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in connection.remove(function: sum) }
            await #expect(throws: ISO.`9075`.`3`.Error.self) {
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    _ = try Reading.select { SQL.Window.Function(aggregate: sum($0.amount, duplicates: .kept)).over() }.fetch.all(connection)
                }
            }
        }

        @Test func `every kind of frame that SQL.Window writes gives what SQLite's sum gives`() async throws {
            let sum = Sum()
            let database = try await readings { connection in
                connection.add(function: sum)
                connection.add(function: $tally.windowed)
            }
            let specifications: [String] = [
                #"ORDER BY "name" ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING"#,
                #"ORDER BY "name" ROWS BETWEEN CURRENT ROW AND UNBOUNDED FOLLOWING"#,
                #"PARTITION BY "group" ORDER BY "amount" ROWS BETWEEN 2 PRECEDING AND CURRENT ROW"#,
                #"ORDER BY "amount" RANGE BETWEEN 1 PRECEDING AND 2 FOLLOWING"#,
                #"ORDER BY "group" GROUPS BETWEEN CURRENT ROW AND 1 FOLLOWING"#,
                #"ORDER BY "name" ROWS BETWEEN 2 PRECEDING AND 2 FOLLOWING EXCLUDE CURRENT ROW"#,
                #"ORDER BY "name" ROWS BETWEEN 2 FOLLOWING AND 3 FOLLOWING"#,
            ]
            for specification in specifications {
                let rows = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql(
                        """
                        SELECT COALESCE(SUM("amount") OVER w, 0), "sumint"("amount") OVER w, "tally"("amount") OVER w
                        FROM "reading" WINDOW w AS (\(raw: specification)) ORDER BY "name"
                        """,
                        as: (Int, Int, Int).self
                    )
                    .fetch.all(connection)
                }
                #expect(rows.map(\.1) == rows.map(\.0), "\(specification)")
                #expect(rows.map(\.2) == rows.map(\.0), "\(specification)")
            }
        }

        @Test func `the same function is a plain aggregate`() async throws {
            let sum = Sum()
            let database = try await readings { $0.add(function: sum) }
            let total = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try Reading.select { sum($0.amount, duplicates: .kept) }.fetch.one(connection)
            }
            #expect(total == 21)
            #expect(try sum.invoke([4, 5, 3]) == .int(12))
        }

        @Test(arguments: Callback.allCases)
        fileprivate func `an error of any step reaches the caller and the state is freed`(callback: Callback) async throws {
            let sum = Sum(refuses: callback)
            let database = try await readings { $0.add(function: sum) }
            await #expect {
                _ = try await around(sum, in: database)
            } throws: {
                "\($0)".contains("Refused")
            }
            #expect(sum.ledger.states.load(ordering: .relaxed) == sum.ledger.freed.load(ordering: .relaxed))
        }

        @Test func `each partition has a state of its own, and every state is freed`() async throws {
            let sum = Sum()
            let database = try await readings { $0.add(function: sum) }
            let totals = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try Reading
                    .select { reading in
                        SQL.Window.Function(aggregate: sum(reading.amount, duplicates: .kept)).over { $0.partition(by: reading.group) }
                    }
                    .order { $0.name }
                    .fetch.all(connection)
            }
            #expect(totals == [12, 12, 12, 9, 9])
            #expect(sum.ledger.states.load(ordering: .relaxed) == 2)
            #expect(sum.ledger.freed.load(ordering: .relaxed) == 2)
        }

        @Test func `an aggregate of @DatabaseFunction stands in a window`() async throws {
            let database = try await readings { $0.add(function: $tally.windowed) }
            let totals = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try Reading
                    .select { reading in
                        SQL.Window.Function(aggregate: $tally(reading.amount)).over {
                            $0.order(by: reading.name).rows(between: .preceding(1), and: .following(1))
                        }
                    }
                    .order { $0.name }
                    .fetch.all(connection)
            }
            #expect(totals == [9, 12, 16, 12, 9])
        }

        @Test func `an aggregate registered as before is still refused in a window`() async throws {
            let database = try await readings { $0.add(function: $tally) }
            await #expect(throws: ISO.`9075`.`3`.Error.self) {
                try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    _ = try Reading.select { SQL.Window.Function(aggregate: $tally($0.amount)).over() }.fetch.all(connection)
                }
            }
            let total = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try Reading.select { $tally($0.amount) }.fetch.one(connection)
            }
            #expect(total == 21)
        }

        @Test func `an element that leaves a window which holds none is refused`() throws {
            let tally = $tally.windowed
            var state = tally.initial
            tally.add(4, to: &state)
            try tally.remove(4, from: &state)
            #expect(try tally.value(of: state) == .int(0))
            #expect(throws: ISO.`9075`.`2`.Value.Failure("An element left a window that holds none")) {
                try tally.remove(4, from: &state)
            }
        }

        @Test func `a windowed aggregate is registered as the aggregate it holds`() {
            let windowed = Sum().windowed
            #expect(windowed.name == "sumint")
            #expect(windowed.argumentCount == 1)
            #expect(windowed.isDeterministic)
        }
    }
#endif
