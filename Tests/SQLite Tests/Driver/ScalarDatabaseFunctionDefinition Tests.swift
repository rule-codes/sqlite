#if SQL
    import Byte
    import IETF_RFC_9562
    import ISO_9075_2
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Standard_Library_Extensions_Test_Support
    import Testing
    import Time

    private struct Constant: SQLite.Function.Scalar {
        typealias Input = ()
        typealias Output = String

        var name = "constant"
        var argumentCount: Int? = 0
        var isDeterministic = true
        var value: ISO.`9075`.`2`.Value = .null

        func invoke(_: inout some SQL.Query.Decoder) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value { value }
    }

    private enum Refusal: Swift.Error {
        case step, answer
    }

    private struct Longest: SQLite.Function.Aggregate {
        typealias Input = String
        typealias Output = String

        var refusal: Refusal?

        let name = "longest"
        let argumentCount: Int? = 1
        let isDeterministic = true

        func step(_ decoder: inout some SQL.Query.Decoder) throws(ISO.`9075`.`2`.Value.Failure) -> String {
            if refusal == .step { throw ISO.`9075`.`2`.Value.Failure(Refusal.step) }
            do throws(SQL.Query.Decoding.Error) {
                return try decoder.decode(String.self) ?? ""
            } catch {
                throw ISO.`9075`.`2`.Value.Failure(error)
            }
        }

        func invoke(_ arguments: some Swift.Sequence<String>) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
            if refusal == .answer { throw ISO.`9075`.`2`.Value.Failure(Refusal.answer) }
            guard let longest = arguments.max(by: { $0.utf8.count < $1.utf8.count }) else { return .text("no rows") }
            return .text(longest)
        }
    }

    @Suite(.hang) struct `ScalarDatabaseFunctionDefinition Tests` {
        private static func answer(
            _ sql: ISO.`9075`.`2`.Fragment,
            registering register: @escaping @Sendable (borrowing SQLite.Connection) -> Void
        ) async throws(ISO.`9075`.`3`.Error) -> String? {
            var configuration = SQLite.Configuration()
            configuration.prepare { connection throws(ISO.`9075`.`3`.Error) in register(connection) }
            let database = try Scratch.database(configuration: configuration)
            return try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(sql, as: String.self).fetch.one(connection)
            }
        }

        private static func failure(_ work: () async throws(ISO.`9075`.`3`.Error) -> Void) async -> String {
            do throws(ISO.`9075`.`3`.Error) {
                try await work()
                return "no error"
            } catch {
                return "\(error)"
            }
        }

        @Test(
            arguments: [
                (.null, "null NULL"),
                (.bool(true), "integer 1"),
                (.bool(false), "integer 0"),
                (.int(.min), "integer -9223372036854775808"),
                (.double(1.5), "real 1.5"),
                (.text("it's"), "text 'it''s'"),
                (.text(""), "text ''"),
                (.decimal("1.50"), "text '1.50'"),
                (.timestamp(Time.Instant(secondsSinceUnixEpoch: 60)), "text '1970-01-01 00:01:00.000'"),
                (.json("[]".utf8.map(Byte.init(bitPattern:))), "text '[]'"),
                (.blob([]), "blob X''"),
                (.blob([0, 0xFF].map(Byte.init(bitPattern:))), "blob X'00FF'"),
            ] as [(ISO.`9075`.`2`.Value, String)]
        )
        func `a function gives each kind of value in SQLite's storage class for it`(value: ISO.`9075`.`2`.Value, answer: String) async throws {
            let constant = Constant(value: value)
            let given = try await Self.answer(#"SELECT typeof("constant"()) || ' ' || quote("constant"())"#) { $0.add(function: constant) }
            #expect(given == answer)
        }

        @Test func `a function gives a UUID as its text in lower case`() async throws {
            let constant = Constant(value: .uuid(try IETF.RFC.`9562`.UUID("A0EEBC99-9C0B-4EF8-BB6D-6BB9BD380A11")))
            let given = try await Self.answer(#"SELECT "constant"()"#) { $0.add(function: constant) }
            #expect(given == "a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11")
        }

        @Test(
            arguments: [
                (.array([.int(1)], of: .int), "SQLite has no array values"),
                (.invalid(ISO.`9075`.`2`.Value.Failure("no such answer")), "no such answer"),
                (.timestamp(Time.Instant(secondsSinceUnixEpoch: 1_000_000_000_000_000)), "out of the range"),
            ] as [(ISO.`9075`.`2`.Value, String)]
        )
        func `a value SQLite cannot hold fails the statement with its reason`(value: ISO.`9075`.`2`.Value, reason: String) async {
            let constant = Constant(value: value)
            let failure = await Self.failure { () async throws(ISO.`9075`.`3`.Error) in
                _ = try await Self.answer(#"SELECT "constant"()"#) { $0.add(function: constant) }
            }
            #expect(failure.contains(reason))
        }

        @Test(arguments: [100_000, Int(Int32.max) + 1, .max, -2, .min])
        func `a function of a number of arguments SQLite does not take is not registered`(count: Int) async {
            let failure = await Self.failure { () async throws(ISO.`9075`.`3`.Error) in
                _ = try await Self.answer(#"SELECT "constant"()"#) { $0.add(function: Constant(argumentCount: count)) }
            }
            #expect(failure.contains("no such function: constant"))
        }

        @Test func `a function without a number of arguments takes any`() async throws {
            let given = try await Self.answer(#"SELECT "constant"(1) || "constant"(1, 2, 3)"#) {
                $0.add(function: Constant(argumentCount: nil, value: .text("a")))
            }
            #expect(given == "aa")
        }

        @Test(arguments: [(true, "no error"), (false, "non-deterministic functions prohibited")])
        func `only a deterministic function stands in an index`(isDeterministic: Bool, answer: String) async {
            let failure = await Self.failure { () async throws(ISO.`9075`.`3`.Error) in
                let database = try Scratch.database()
                try await database.write(transaction: .opened) { connection throws(ISO.`9075`.`3`.Error) in
                    connection.add(function: Constant(argumentCount: 1, isDeterministic: isDeterministic, value: .int(1)))
                    try connection.execute(script: #"CREATE TABLE "entry" ("id" INTEGER); CREATE INDEX "one" ON "entry" ("constant"("id"))"#)
                }
            }
            #expect(failure.contains(answer))
        }

        private static func longest(_ refusal: Refusal?, over rows: ISO.`9075`.`2`.Fragment) async throws(ISO.`9075`.`3`.Error) -> String? {
            try await answer(#"WITH "word"("text") AS (\#(rows)) SELECT "longest"("text") FROM "word""#) {
                $0.add(function: Longest(refusal: refusal))
            }
        }

        @Test func `an aggregate gives an answer over many rows, and over none`() async throws {
            #expect(try await Self.longest(nil, over: "VALUES ('a'), ('abc'), ('ab')") == "abc")
            #expect(try await Self.longest(nil, over: "SELECT 'a' WHERE 0") == "no rows")
        }

        @Test(arguments: [(Refusal.step, "step"), (.answer, "answer")])
        fileprivate func `an error of an aggregate fails the statement`(refusal: Refusal, reason: String) async {
            let failure = await Self.failure { () async throws(ISO.`9075`.`3`.Error) in
                _ = try await Self.longest(refusal, over: "VALUES ('a'), ('b')")
            }
            #expect(failure.contains(reason))
        }
    }
#endif
