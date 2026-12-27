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

        @Test func `the column with the higher weight decides the order of a match`() async throws {
            let database = try await Self.database()
            let answers = try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"INSERT INTO "story" VALUES ('sun', 'moon'), ('moon', 'sun')"#).execute(connection)
                let sun = Story.where { $0.match("sun") }
                return (
                    try sun.order { $0.bm25([\.title: 10]) }.select(\.title).fetch.all(connection),
                    try sun.order { $0.bm25([\.body: 10]) }.select(\.title).fetch.all(connection)
                )
            }
            #expect(answers.0 == ["sun", "moon"])
            #expect(answers.1 == ["moon", "sun"])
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

        @Test func `a key path that is no column is refused when the ranked statement runs`() async throws {
            let database = try await Self.database()
            await #expect {
                _ = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    try Story.where { $0.match("sea") }.order { $0.bm25([\.title.count: 10]) }.select(\.title).fetch.all(connection)
                }
            } throws: {
                "\($0)".contains("is no column of Story to rank by")
            }
        }
    }
#endif
