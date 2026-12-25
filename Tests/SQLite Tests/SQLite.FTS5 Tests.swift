#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Testing

    @Table
    private struct Story: SQLite.FTS5 {
        var title: String
        var body: String
    }

    @Suite struct `SQLite.FTS5 Tests` {
        private static func database() async throws -> SQLite.Database {
            let database = try SQLite.Database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE VIRTUAL TABLE "story" USING fts5("title", "body")"#).execute(connection)
                try #sql(#"INSERT INTO "story" VALUES ('Sea', 'a long walk by the sea'), ('Hill', 'the sea is far from the hill')"#)
                    .execute(connection)
            }
            return database
        }

        @Test func `a match finds rows by any column or by one`() async throws {
            let database = try await Self.database()
            let answers = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                (
                    try Story.where { $0.match("sea") }.select(\.title).fetch.all(connection),
                    try Story.where { $0.title.match("hill") }.select(\.title).fetch.all(connection)
                )
            }
            #expect(answers.0.sorted() == ["Hill", "Sea"])
            #expect(answers.1 == ["Hill"])
        }

        @Test func `a match is ranked, weighed by column`() async throws {
            let database = try await Self.database()
            let answers = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                (
                    try Story.where { $0.match("sea") }.order { $0.bm25() }.select(\.title).fetch.all(connection),
                    try Story.where { $0.match("sea") }.order { $0.bm25([\.title: 10]) }.select(\.title).fetch.all(connection),
                    try Story.where { $0.match("sea") }.select(\.rank).fetch.all(connection)
                )
            }
            #expect(answers.0.first == "Sea")
            #expect(answers.1.first == "Sea")
            #expect(answers.2.count == 2)
        }

        @Test func `a match is highlighted and cut to a snippet`() async throws {
            let database = try await Self.database()
            let answers = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                (
                    try Story.where { $0.match("walk") }.select { $0.body.highlight("[", "]") }.fetch.all(connection),
                    try Story.where { $0.match("walk") }.select { $0.body.snippet("[", "]", "…", 2) }.fetch.all(connection)
                )
            }
            #expect(answers.0 == ["a long [walk] by the sea"])
            #expect(answers.1.first?.contains("[walk]") == true)
        }
    }
#endif
