#if SQL
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Standard_Library_Extensions_Test_Support
    import Testing
    import Time

    @Table
    private struct Model {
        var date: Time.Instant
    }

    @Suite(.hang) struct `Migration Tests` {
        @Test func `written by GRDB decodes as an instant`() async throws {
            let database = try SQLite.Database()
            let instant = try await database.write { db in
                try #sql(#"CREATE TABLE "model" ("date" TEXT NOT NULL)"#).execute(db)
                try #sql(#"INSERT INTO "model" ("date") VALUES ('1970-01-01 00:02:03.456')"#).execute(db)
                return try Model.all.fetch.one(db)?.date
            }
            let date = try #require(instant)
            #expect(date.seconds == 123)
            #expect(date.nanoseconds == 456_000_000)
        }
    }
#endif
