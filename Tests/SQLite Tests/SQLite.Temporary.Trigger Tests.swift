#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Testing
    import Time

    @Table
    struct Errand: Equatable {
        let id: Int
        var title: String
        var touched: Int
        var changed: Time.Instant?
    }

    @Table
    struct Audit: Equatable {
        var event: String
    }

    @Suite struct `SQLite.Temporary.Trigger Tests` {
        private static func database(_ trigger: SQLite.Temporary.Trigger<Errand>) async throws -> SQLite.Database {
            let database = try SQLite.Database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(
                    #"CREATE TABLE "errand" ("id" INTEGER PRIMARY KEY, "title" TEXT NOT NULL, "touched" INTEGER NOT NULL DEFAULT 0, "changed" TEXT)"#
                )
                .execute(connection)
                try #sql(#"CREATE TABLE "audit" ("event" TEXT NOT NULL)"#).execute(connection)
                try #sql(#"INSERT INTO "errand" ("id", "title") VALUES (1, 'a')"#).execute(connection)
                try trigger.execute(connection)
            }
            return database
        }

        private static func row(_ database: SQLite.Database, _ sql: ISO.`9075`.`2`.Fragment) async throws -> String? {
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql("\(sql)", as: String?.self).fetch.one(connection).flatMap(\.self)
            }
        }

        private static func run(_ database: SQLite.Database, _ sql: String) async throws {
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql("\(raw: sql)").execute(connection)
            }
        }

        private static let touched: ISO.`9075`.`2`.Fragment = #"SELECT CAST("touched" AS TEXT) FROM "errand" WHERE "id" = (SELECT max("id") FROM "errand")"#
        private static let stamped: ISO.`9075`.`2`.Fragment = #"SELECT "changed" FROM "errand" WHERE "id" = (SELECT max("id") FROM "errand")"#
        private static let events: ISO.`9075`.`2`.Fragment = #"SELECT group_concat("event", ',') FROM "audit""#
        private static let insert = #"INSERT INTO "errand" ("id", "title") VALUES (2, 'b')"#
        private static let update = #"UPDATE "errand" SET "title" = 'c' WHERE "id" = 1"#

        @Test func `an insert trigger runs its statements for the new row`() async throws {
            let database = try await Self.database(
                Errand.trigger(after: .insert(forEachRow: { new in #sql("INSERT INTO \"audit\" VALUES (\(new.title))", as: Void.self) }))
            )
            try await Self.run(database, Self.insert)
            #expect(try await Self.row(database, Self.events) == "b")
        }

        @Test func `an insert trigger fires only when its condition holds`() async throws {
            let database = try await Self.database(
                Errand.trigger(
                    after: .insert(
                        forEachRow: { new in #sql("INSERT INTO \"audit\" VALUES (\(new.title))", as: Void.self) },
                        when: { new in new.title.eq("z") }
                    )
                )
            )
            try await Self.run(database, Self.insert)
            #expect(try await Self.row(database, Self.events) == nil)
        }

        @Test func `an insert trigger touches the new row`() async throws {
            let database = try await Self.database(
                Errand.trigger(after: .insert(touch: { $0.touched += 1 }))
            )
            try await Self.run(database, Self.insert)
            #expect(try await Self.row(database, Self.touched) == "1")
        }

        @Test func `an insert trigger stamps a date with the current time or a given one`() async throws {
            let now = try await Self.database(Errand.trigger(after: .insert(touch: \.changed)))
            try await Self.run(now, Self.insert)
            #expect(try await Self.row(now, Self.stamped) != nil)
            let given = try await Self.database(
                Errand.trigger(after: .insert(touch: \.changed, date: SQL.Expression("'2000-01-01'")))
            )
            try await Self.run(given, Self.insert)
            #expect(try await Self.row(given, Self.stamped) == "2000-01-01")
        }

        @Test func `an update trigger runs for any column or only for those it names`() async throws {
            let any = try await Self.database(
                Errand.trigger(after: .update(forEachRow: { old, _ in #sql("INSERT INTO \"audit\" VALUES (\(old.title))", as: Void.self) }))
            )
            try await Self.run(any, Self.update)
            #expect(try await Self.row(any, Self.events) == "a")
            let named = try await Self.database(
                Errand.trigger(
                    after: .update(
                        of: { $0.touched },
                        forEachRow: { _, new in #sql("INSERT INTO \"audit\" VALUES (\(new.title))", as: Void.self) },
                        when: { old, new in old.id.eq(new.id) }
                    )
                )
            )
            try await Self.run(named, Self.update)
            #expect(try await Self.row(named, Self.events) == nil)
            try await Self.run(named, #"UPDATE "errand" SET "touched" = 1"#)
            #expect(try await Self.row(named, Self.events) == "c")
        }

        @Test func `an update trigger touches the row`() async throws {
            let database = try await Self.database(Errand.trigger(after: .update(touch: { $0.touched += 1 })))
            try await Self.run(database, Self.update)
            #expect(try await Self.row(database, Self.touched) == "1")
        }

        @Test func `an update trigger stamps a date`() async throws {
            let now = try await Self.database(Errand.trigger(after: .update(touch: \.changed)))
            try await Self.run(now, Self.update)
            #expect(try await Self.row(now, Self.stamped) != nil)
            let given = try await Self.database(
                Errand.trigger(after: .update(touch: \.changed, date: SQL.Expression("'2000-01-01'")))
            )
            try await Self.run(given, Self.update)
            #expect(try await Self.row(given, Self.stamped) == "2000-01-01")
        }

        @Test func `an update trigger of named columns touches or stamps`() async throws {
            let counted = try await Self.database(
                Errand.trigger(after: .update(of: { $0.title }, touch: { $0.touched += 1 }))
            )
            try await Self.run(counted, Self.update)
            #expect(try await Self.row(counted, Self.touched) == "1")
            let now = try await Self.database(Errand.trigger(after: .update(of: { $0.title }, touch: \.changed)))
            try await Self.run(now, Self.update)
            #expect(try await Self.row(now, Self.stamped) != nil)
            let given = try await Self.database(
                Errand.trigger(after: .update(of: { $0.title }, touch: \.changed, date: SQL.Expression("'2000-01-01'")))
            )
            try await Self.run(given, Self.update)
            #expect(try await Self.row(given, Self.stamped) == "2000-01-01")
        }

        @Test func `a delete trigger runs for the old row, before or after it`() async throws {
            let delete = #"DELETE FROM "errand""#
            for trigger in [
                Errand.trigger(after: .delete(forEachRow: { old in #sql("INSERT INTO \"audit\" VALUES (\(old.title))", as: Void.self) })),
                Errand.trigger(before: .delete(forEachRow: { old in #sql("INSERT INTO \"audit\" VALUES (\(old.title))", as: Void.self) }, when: { $0.id.eq(1) })),
            ] {
                let database = try await Self.database(trigger)
                try await Self.run(database, delete)
                #expect(try await Self.row(database, Self.events) == "a")
            }
        }

        @Test func `a trigger is named, kept when there already, and dropped`() async throws {
            let trigger = Errand.trigger(
                "audit_delete",
                existing: .ignored,
                after: .delete(forEachRow: { old in #sql("INSERT INTO \"audit\" VALUES (\(old.title))", as: Void.self) })
            )
            let database = try await Self.database(trigger)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try trigger.execute(connection)
                try trigger.drop().execute(connection)
                try trigger.drop(missing: .ignored).execute(connection)
            }
            try await Self.run(database, #"DELETE FROM "errand""#)
            #expect(try await Self.row(database, Self.events) == nil)
        }

        @Test func `an update trigger names each of its columns`() throws {
            let trigger = Errand.trigger(
                "stamp",
                after: .update(of: { ($0.touched, $0.title) }, touch: \.changed, date: SQL.Expression("'2000-01-01'"))
            )
            let sql = try SQLite().inline(trigger.query)
            #expect(sql.contains(#"AFTER UPDATE OF "touched", "title" ON "errand""#), "\(sql)")
        }
    }
#endif
