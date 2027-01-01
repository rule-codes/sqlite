#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQL_Migrations
    import SQLite
    import SQLite_SQL
    import SQLite_Test_Support
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang) struct `Rebuild Tests` {
        private static func migrator(rebuild: String) -> SQL.Migrator<SQLite.Database> {
            var migrator = SQL.Migrator<SQLite.Database>()
            migrator.register("Create lists and items") { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.execute(#"CREATE TABLE "lists" ("id" INTEGER PRIMARY KEY, "title" TEXT NOT NULL)"#)
                _ = try connection.execute(
                    #"CREATE TABLE "items" ("id" INTEGER PRIMARY KEY, "list" INTEGER NOT NULL REFERENCES "lists" ("id") ON DELETE CASCADE)"#
                )
                _ = try connection.execute(#"INSERT INTO "lists" VALUES (1, 'Groceries')"#)
                _ = try connection.execute(#"INSERT INTO "items" VALUES (1, 1), (2, 1)"#)
            }
            migrator.register("Rebuild lists") { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.execute(#"CREATE TABLE "lists_new" ("id" INTEGER PRIMARY KEY, "title" TEXT NOT NULL, "rank" INTEGER)"#)
                _ = try connection.execute(ISO.`9075`.`2`.Fragment(rebuild))
                _ = try connection.execute(#"DROP TABLE "lists""#)
                _ = try connection.execute(#"ALTER TABLE "lists_new" RENAME TO "lists""#)
            }
            return migrator
        }

        @Test func `a migration that rebuilds a parent table keeps the rows that refer to it`() async throws {
            let database = try SQLite.Database()
            try await Self.migrator(rebuild: #"INSERT INTO "lists_new" SELECT "id", "title", NULL FROM "lists""#).migrate(database)
            let items = try await database.read { connection in
                try #sql(#"SELECT count(*) FROM "items""#, as: Int.self).fetch.one(connection)
            }
            #expect(items == 2)
            let enforced = try await database.write { connection in
                try #sql("PRAGMA foreign_keys", as: Int.self).fetch.one(connection)
            }
            #expect(enforced == 1)
        }

        @Test func `a migration that leaves a key that refers to no row fails, and foreign keys stay on`() async throws {
            let database = try SQLite.Database()
            await #expect(throws: SQL.Migrator<SQLite.Database>.Error.self) {
                try await Self.migrator(rebuild: "SELECT 1").migrate(database)
            }
            let lists = try await database.read { connection in
                try #sql(#"SELECT count(*) FROM "lists""#, as: Int.self).fetch.one(connection)
            }
            #expect(lists == 1)
            let enforced = try await database.write { connection in
                try #sql("PRAGMA foreign_keys", as: Int.self).fetch.one(connection)
            }
            #expect(enforced == 1)
        }

        @Test func `a write without a transaction that leaves one open rolls it back, and the next write works`() async throws {
            let database = try SQLite.Database()
            try await database.write { connection in
                try connection.execute(sql: #"CREATE TABLE "notes" ("id" INTEGER PRIMARY KEY)"#)
            }
            await #expect(throws: (any Swift.Error).self) {
                try await database.write(transaction: .omitted) { connection in
                    try connection.execute(sql: "BEGIN IMMEDIATE TRANSACTION")
                    try connection.execute(sql: #"INSERT INTO "notes" VALUES (1)"#)
                }
            }
            try await database.write { connection in
                try connection.execute(sql: #"INSERT INTO "notes" VALUES (2)"#)
            }
            let notes = try await database.read { connection in
                try #sql(#"SELECT count(*) FROM "notes""#, as: Int.self).fetch.one(connection)
            }
            #expect(notes == 1)
        }
    }
#endif
