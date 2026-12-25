#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Testing

    @Table
    private struct Stock {
        let id: Int
        var name: String
    }

    @Table
    private struct Shortlist {
        var name: String
    }

    @Suite struct `SQLite.Temporary.View Tests` {
        private static func database() async throws -> SQLite.Database {
            let database = try SQLite.Database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "stock" ("id" INTEGER PRIMARY KEY, "name" TEXT NOT NULL)"#).execute(connection)
                try #sql(#"INSERT INTO "stock" VALUES (1, 'a'), (2, 'b')"#).execute(connection)
            }
            return database
        }

        @Test func `a view shows its selection until it is dropped`() async throws {
            let database = try await Self.database()
            let names = try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                let view = Shortlist.view(existing: .ignored, as: Stock.where { $0.id.eq(2) }.select { Shortlist.Columns(name: $0.name) })
                try view.execute(connection)
                try view.execute(connection)
                return try Shortlist.all.select(\.name).fetch.all(connection)
            }
            #expect(names == ["b"])
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                let view = Shortlist.view(as: Stock.all.select { Shortlist.Columns(name: $0.name) })
                try view.drop().execute(connection)
                try view.drop(missing: .ignored).execute(connection)
            }
            await #expect(throws: (any Swift.Error).self) {
                try await database.read { connection throws(ISO.`9075`.`3`.Error) in try Shortlist.all.fetch.all(connection) }
            }
        }

        @Test func `a trigger can insert instead of a view`() async throws {
            let database = try await Self.database()
            let names = try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                let view = Shortlist.view(as: Stock.all.select { Shortlist.Columns(name: $0.name) })
                let trigger = Shortlist.trigger(
                    insteadOf: .insert(forEachRow: { new in #sql(#"INSERT INTO "stock" ("name") VALUES (\#(new.name))"#, as: Void.self) })
                )
                try view.execute(connection)
                try trigger.execute(connection)
                try #sql(#"INSERT INTO "shortlist" VALUES ('c')"#).execute(connection)
                return try Stock.all.order(by: \.id).select(\.name).fetch.all(connection)
            }
            #expect(names == ["a", "b", "c"])
        }
    }
#endif
