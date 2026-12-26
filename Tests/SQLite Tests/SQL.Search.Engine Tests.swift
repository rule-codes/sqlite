#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQL_Test_Support
    import SQLite
    import SQLite_SQL
    import Testing

    @Suite(.timeLimit(.minutes(1))) struct `SQL.Search.Engine Tests` {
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

        @Test func `SQLite answers a search among 8000 documents in time`() async throws {
            let violations = try await Laws.prompt(of: SQLite.Database(), engine: .sqlite)
            #expect(violations == [])
        }

        @Test func `a group is an FTS5 column filter of quoted words`() throws {
            let group = SQL.Search.Query.Group(words: ["a\"b", "c"])
            #expect(SQLite.Search.expression(.init(\Searched.Definition.body), group) == #"{body} : ("a""b" OR "c")"#)
        }
    }

    @Table("searched")
    private struct Searched {
        let id: Int
        var body: String
    }
#endif
