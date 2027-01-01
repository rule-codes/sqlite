#if SQL && Observation
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Standard_Library_Extensions_Test_Support
    import Testing

    @MainActor
    @Suite(.hang) struct `SQLite.Observed.One Tests` {
        @Test func `an optional fetch is nil while no row matches, and holds the row once one does`() async throws {
            let database = try await chores()
            @SQLite.Observed.One(Chore.where { $0.id.eq(9) }.select(\.title), database: database) var title: String?
            #expect(title == nil)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"INSERT INTO "chore" VALUES (9, 'Late', NULL)"#).execute(connection)
            }
            #expect(title == "Late")
        }

        @Test func `an optional fetch holds the first row at once`() async throws {
            let database = try await chores()
            @SQLite.Observed.One(Chore.where { $0.id.eq(1) }.select(\.title), database: database) var title: String?
            #expect(title == "Milk")
        }

        @Test func `an optional fetch returns to nil when its row is deleted`() async throws {
            let database = try await chores()
            @SQLite.Observed.One(Chore.where { $0.id.eq(1) }.select(\.title), database: database) var title: String?
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"DELETE FROM "chore" WHERE "id" = 1"#).execute(connection)
            }
            #expect(title == nil)
        }

        @Test func `a fetch with a default keeps the default until a row exists`() async throws {
            let database = try await chores()
            @SQLite.Observed.One(wrappedValue: "none", Chore.where { $0.id.eq(9) }.select(\.title), database: database) var title: String
            #expect(title == "none")
        }

        @Test func `a fetch with a default holds the row that exists`() async throws {
            let database = try await chores()
            @SQLite.Observed.One(wrappedValue: "none", Chore.where { $0.id.eq(1) }.select(\.title), database: database) var title: String
            #expect(title == "Milk")
        }

        @Test func `cancelling one fetch does not cancel another`() async throws {
            let database = try await chores()
            @SQLite.Observed.One(Chore.where { $0.id.eq(1) }.select(\.title), database: database) var first: String?
            @SQLite.Observed.One(Chore.where { $0.id.eq(1) }.select(\.title), database: database) var second: String?
            $first.cancel()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"UPDATE "chore" SET "title" = 'Oat milk' WHERE "id" = 1"#).execute(connection)
            }
            #expect(first == "Milk")
            #expect(second == "Oat milk")
        }
    }
#endif
