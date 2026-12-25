#if SQL
    import IETF_RFC_9562
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Testing
    import Time

    extension SQLite.Modifier {
        fileprivate static var endOfMonth: Self { .start(of: .month).months(1).days(-1) }
    }

    @Table
    private struct Flag: Codable {
        var on: Bool
    }

    @Suite struct `SQLite.Expression Tests` {
        private func answer(_ fragment: ISO.`9075`.`2`.Fragment) async throws -> String? {
            let database = try SQLite.Database()
            return try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql("SELECT CAST(\(fragment) AS TEXT)", as: String?.self).fetch.one(connection).flatMap(\.self)
            }
        }

        @Test func `the built-in collations compare as SQLite names them`() async throws {
            let text: SQL.Expression<String> = SQL.Expression("'a '")
            #expect(try await answer(text.collate(.nocase).eq("A ").fragment) == "1")
            #expect(try await answer(text.collate(.binary).eq("A ").fragment) == "0")
            #expect(try await answer(text.collate(.rtrim).eq("a").fragment) == "1")
        }

        @Test func `a likelihood does not change the answer`() async throws {
            let condition: SQL.Expression<Bool> = SQL.Expression("1")
            #expect(try await answer(condition.likely().fragment) == "1")
            #expect(try await answer(condition.unlikely().fragment) == "1")
            #expect(try await answer(condition.likelihood(0.5).fragment) == "1")
        }

        @Test func `the text functions answer as SQLite does`() async throws {
            let text: SQL.Expression<String> = SQL.Expression("'abc'")
            let digits: SQL.Expression<String> = SQL.Expression("'4142'")
            let pattern: SQL.Expression<String> = SQL.Expression("'b'")
            #expect(try await answer(text.glob("a*").fragment) == "1")
            #expect(try await answer(text.instr(pattern).fragment) == "2")
            #expect(try await answer(text.quote().fragment) == "'abc'")
            #expect(try await answer(text.unicode().fragment) == "97")
            #expect(try await answer(digits.unhex().fragment) == "AB")
            let spaced: SQL.Expression<String> = SQL.Expression("'41 42'")
            let separator: SQL.Expression<String> = SQL.Expression("' '")
            #expect(try await answer(spaced.unhex(separator).fragment) == "AB")
        }

        @Test func `the number and byte functions answer as SQLite does`() async throws {
            let number: SQL.Expression<Int> = SQL.Expression("-3")
            let bytes: SQL.Expression<[Byte]> = SQL.Expression("x'0aff'")
            let two: SQL.Expression<Int> = SQL.Expression("2")
            #expect(try await answer(number.sign().fragment) == "-1")
            #expect(try await answer(bytes.hex().fragment) == "0AFF")
            #expect(try await answer("length(\(two.randomblob().fragment))") == "2")
            #expect(try await answer("hex(\(two.zeroblob().fragment))") == "0000")
        }

        @Test func `a null takes the other value`() async throws {
            let absent: SQL.Expression<Int?> = SQL.Expression("NULL")
            let other: SQL.Expression<Int> = SQL.Expression("2")
            let fallback: SQL.Expression<Int?> = SQL.Expression("3")
            #expect(try await answer(absent.ifnull(other).fragment) == "2")
            #expect(try await answer(absent.ifnull(fallback).fragment) == "3")
        }

        @Test func `values of many rows are joined or added up`() async throws {
            let database = try SQLite.Database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "word" ("value" TEXT, "count" INTEGER)"#).execute(connection)
                try #sql(#"INSERT INTO "word" VALUES ('b', 1), ('a', 2), ('a', 2)"#).execute(connection)
            }
            let value: SQL.Expression<String> = SQL.Expression(#""value""#)
            let count: SQL.Expression<Int> = SQL.Expression(#""count""#)
            let separator: SQL.Expression<String> = SQL.Expression("'-'")
            let queries: [(ISO.`9075`.`2`.Fragment, String)] = [
                (value.joined(separator: separator, filter: value.eq("a")).fragment, "a-a"),
                (value.joined(order: value).fragment, "a,a,b"),
                (value.joined(separator: separator, order: value).fragment, "a-a-b"),
                (value.joined(duplicates: .removed, order: value).fragment, "a,b"),
                (value.joined(duplicates: .removed, filter: value.eq("b")).fragment, "b"),
                (value.joined().fragment, "b,a,a"),
                (count.total().fragment, "5.0"),
                (count.total(duplicates: .removed).fragment, "3.0"),
            ]
            for (aggregate, expected) in queries {
                let answer = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql("SELECT CAST(\(aggregate) AS TEXT) FROM \"word\"", as: String.self).fetch.one(connection)
                }
                #expect(answer == expected)
            }
        }

        @Test func `a change count follows a write`() async throws {
            let database = try SQLite.Database()
            let changes = try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "word" ("value" TEXT)"#).execute(connection)
                try #sql(#"INSERT INTO "word" VALUES ('a'), ('b')"#).execute(connection)
                return (try SQLite.Changes.last.fetch.one(connection), try SQLite.Changes.total.fetch.one(connection))
            }
            #expect(changes.0 == 2)
            #expect(changes.1 == 2)
        }

        @Test func `the schema table says what exists`() async throws {
            let database = try SQLite.Database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "word" ("value" TEXT)"#).execute(connection)
            }
            let answers = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                (
                    try SQLite.Schema.contains("table", named: "word").fetch.one(connection),
                    try SQLite.Schema.contains("index", named: "word").fetch.one(connection),
                    try SQLite.Schema.count.fetch.one(connection)
                )
            }
            #expect(answers.0 == true)
            #expect(answers.1 == false)
            #expect(answers.2 == 1)
        }

        @Test func `a plan says how a statement reads`() async throws {
            let database = try SQLite.Database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "word" ("value" TEXT)"#).execute(connection)
            }
            let steps = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try SQLite.Plan.of(#sql(#"SELECT * FROM "word""#, as: Void.self)).fetch.all(connection)
            }
            #expect(steps.map(\.detail) == ["SCAN word"])
        }

        @Test func `a UUID is stored as bytes or as upper case text`() async throws {
            let uuid = try IETF.RFC.`9562`.UUID("a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11")
            let database = try SQLite.Database()
            let answers = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                (
                    try #sql("SELECT \(SQLite.Identifier.Bytes(output: uuid))", as: SQLite.Identifier.Bytes.self).fetch.one(connection),
                    try #sql("SELECT \(SQLite.Identifier.Uppercased(output: uuid))", as: SQLite.Identifier.Uppercased.self).fetch.one(connection),
                    try #sql("SELECT typeof(\(SQLite.Identifier.Bytes(output: uuid)))", as: String.self).fetch.one(connection)
                )
            }
            #expect(answers.0?.output == uuid)
            #expect(answers.1?.output == uuid)
            #expect(answers.2 == "blob")
            await #expect(throws: (any Swift.Error).self) {
                try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql("SELECT x'00'", as: SQLite.Identifier.Bytes.self).fetch.one(connection)
                }
            }
            await #expect(throws: (any Swift.Error).self) {
                try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql("SELECT 'none'", as: SQLite.Identifier.Uppercased.self).fetch.one(connection)
                }
            }
        }

        @Test func `an instant is stored as a Unix second or a Julian day`() async throws {
            let instant = Time.Instant(secondsSinceUnixEpoch: 86_400)
            let database = try SQLite.Database()
            let answers = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                (
                    try #sql("SELECT \(SQLite.Instant.Unix(output: instant))", as: SQLite.Instant.Unix.self).fetch.one(connection),
                    try #sql("SELECT \(SQLite.Instant.Julian(output: instant))", as: SQLite.Instant.Julian.self).fetch.one(connection)
                )
            }
            #expect(answers.0?.output == instant)
            #expect(answers.1?.output == instant)
        }

        @Test func `a JSON object writes its booleans as true and false`() async throws {
            let database = try SQLite.Database()
            let answer = try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "flag" ("on" INTEGER NOT NULL)"#).execute(connection)
                try #sql(#"INSERT INTO "flag" VALUES (1)"#).execute(connection)
                return try #sql("SELECT json(\(Flag.columns.json.fragment)) FROM \(Flag.self)", as: String.self).fetch.one(connection)
            }
            #expect(answer == #"{"on":true}"#)
        }

        @Test func `a named modifier of a consumer chains after another`() async throws {
            let start = SQL.Expression<Time.Instant>("'2024-01-31 10:20:30'")
            #expect(try await answer(start(.days(1).endOfMonth).strftime("%d").fragment) == "29")
        }
    }
#endif
