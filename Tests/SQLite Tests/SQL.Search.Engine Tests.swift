#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQL_Test_Support
    import SQLite
    import SQLite_SQL
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang) struct `SQL.Search.Engine Tests` {
        @Test func `SQLite's full-text search keeps the search laws over FTS5`() async throws {
            let violations = try await Laws.search(
                of: SQLite.Database(),
                engine: .sqlite,
                create: #"CREATE VIRTUAL TABLE "sql_search_laws" USING fts5("id" UNINDEXED, "body", tokenize='porter unicode61')"#
            )
            #expect(violations == [])
        }

        @Test func `SQLite's search index keeps the index laws`() async throws {
            let violations = try await Laws.indexed(of: SQLite.Database(), engine: .sqlite)
            #expect(violations == [])
        }

        @Test func `SQLite answers a search among 8000 documents through its indexes`() async throws {
            let violations = try await Laws.prompt(of: SQLite.Database(), engine: .sqlite, plan: .sqlite)
            #expect(violations == [])
        }

        @Test func `the search law finds a search whose words lost their index`() async throws {
            let violations = try await Laws.prompt(
                of: SQLite.Database(),
                engine: .sqlite,
                plan: .sqlite,
                after: [
                    #"CREATE TABLE "unindexed" AS SELECT * FROM "sql_search_prompt_laws_words""#,
                    #"DROP TABLE "sql_search_prompt_laws_words""#,
                    #"ALTER TABLE "unindexed" RENAME TO "sql_search_prompt_laws_words""#,
                ]
            )
            #expect(violations != [])
        }

        @Test(arguments: ["\u{301}", "\u{200D}"])
        func `a quote in a searched word is doubled whatever scalar follows it`(joined: String) {
            let group = SQL.Search.Query.Group("a\"" + joined + "b")
            let expected = "{body} : (\"a\"\"" + joined + "b\")"
            #expect(Array(SQLite.Search.expression(.init(\Searched.Definition.body), group).utf8) == Array(expected.utf8))
        }

        @Test(arguments: ["\u{301}", "\u{200D}"], [("", "b"), ("a", "b"), ("a", "")])
        func `SQLite reads a quoted text back whole`(joined: String, around: (before: String, after: String)) async throws {
            let text = around.before + "'" + joined + around.after
            let read = try await SQLite.Database().read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql("SELECT \(text: text)", as: String.self).fetch.one(connection)
            }
            #expect(read.map { Array($0.utf8) } == Array(text.utf8))
        }

        @Test func `a group is an FTS5 column filter of quoted words`() throws {
            let group = SQL.Search.Query.Group("a\"b", ["c"])
            #expect(SQLite.Search.expression(.init(\Searched.Definition.body), group) == #"{body} : ("a""b" OR "c")"#)
        }
    }

    @Table("searched")
    private struct Searched {
        let id: Int
        var body: String
    }
#endif
