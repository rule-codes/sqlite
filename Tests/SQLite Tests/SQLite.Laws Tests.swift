#if SQL
    import ISO_9075_2
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import SQLite_Test_Support
    import Testing

    @Table
    private struct Note: SQLite.FTS5 {
        var body: String
    }

    @DatabaseFunction
    private func doubled(_ value: Int) -> Int {
        value * 2
    }

    @DatabaseFunction
    private func summed(_ values: some Swift.Sequence<Int>) -> Int {
        values.reduce(0, +)
    }

    private struct Lines: SQLite.Tokenizer.`Protocol` {
        static let name = "lines"

        init(arguments: [String]) {}

        func tokens(
            in text: String,
            for reason: SQLite.Tokenizer.Reason,
            base: [SQLite.Tokenizer.Token]
        ) -> [SQLite.Tokenizer.Token] {
            [SQLite.Tokenizer.Token(text, at: 0..<text.utf8.count)]
        }
    }

    private struct Bodies: SQLite.Request {
        func fetch(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> [String] {
            try Note.all.fetch.all(connection).map { $0.body }
        }
    }

    @Suite struct `SQLite.Laws Tests` {
        @Test func `the values of the package keep themselves at their affinity`() async throws {
            let database = try SQLite.Database()
            let kept = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                [
                    SQLite.Laws.keeps(7, on: connection),
                    SQLite.Laws.keeps(1.5, on: connection),
                    SQLite.Laws.keeps("seven", on: connection),
                ]
            }
            #expect(kept == [true, true, true])
        }

        @Test func `the canonical collation orders texts`() {
            #expect(SQLite.Laws.orders(SQLite.Canonical(), ["", "a", "b", "ab", "\u{E9}", "e\u{301}"]))
        }

        @Test func `a full-text table is searched`() async throws {
            let database = try SQLite.Database()
            let holds = try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE VIRTUAL TABLE "note" USING fts5("body")"#).execute(connection)
                try #sql(#"INSERT INTO "note" VALUES ('sea')"#).execute(connection)
                return SQLite.Laws.searches(Note.self, for: "sea", on: connection) && SQLite.Laws.repeats(Bodies(), on: connection)
            }
            #expect(holds)
        }

        @Test func `functions are declared and registered`() async throws {
            let database = try SQLite.Database()
            let holds = try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                [
                    SQLite.Laws.declares($doubled),
                    SQLite.Laws.registers(scalar: $doubled, on: connection),
                    SQLite.Laws.registers(aggregate: $summed, on: connection),
                    SQLite.Laws.registers(window: SQLite.Function.Windowed($summed), on: connection),
                ]
            }
            #expect(holds == [true, true, true, true])
        }

        @Test func `a tokenizer gives ranges of its text`() {
            #expect(SQLite.Laws.tokenizes(Lines.self, "a long walk"))
        }
    }
#endif
