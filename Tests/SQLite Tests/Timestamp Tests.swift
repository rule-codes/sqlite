#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Standard_Library_Extensions_Test_Support
    import Testing
    import Time

    @Table
    private struct Record: Equatable {
        let id: Int
        var instant: Time.Instant
    }

    @Suite(.hang) struct `Timestamp Tests` {
        @Test func `round-trips an instant through insert and update`() async throws {
            let database = try SQLite.Database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(
                    """
                    CREATE TABLE "record" (
                      "id" INTEGER PRIMARY KEY AUTOINCREMENT,
                      "instant" TEXT NOT NULL
                    ) STRICT
                    """
                )
                .execute(connection)
            }
            let instant = try Time.Instant(secondsSinceUnixEpoch: 1_771_416_482, nanosecondFraction: 61_000_000)
            let inserted = try #require(
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try Record.insert { Record.Draft(instant: instant) }.returning(\.self).fetch.one(connection)
                }
            )
            let updated = try #require(
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try Record.update(inserted).returning(\.self).fetch.one(connection)
                }
            )
            #expect(inserted.instant == instant)
            #expect(updated.instant == instant)
        }

        @Test func `the day of a timestamp, days added and subtracted, an integer as text and an ordered string aggregate`() async throws {
            let database = try SQLite.Database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "record" ("id" INTEGER PRIMARY KEY AUTOINCREMENT, "instant" TEXT NOT NULL) STRICT"#).execute(connection)
            }
            let instant = try Time.Instant(secondsSinceUnixEpoch: 1_767_275_110, nanosecondFraction: 250_000_000)
            let row = try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try Record.insert { Record.Draft(instant: instant) }.execute(connection)
                return
                    try Record
                    .select { ($0.instant.day(), $0.instant.adding(days: 3), $0.instant.subtracting(days: 3), $0.id.text()) }
                    .fetch.one(connection)
            }
            let joined = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try Record.select { $0.id.text().concatenated(separator: ", ", order: $0.id) }.fetch.one(connection)
            }
            #expect(row?.0 == (try Time.Instant(secondsSinceUnixEpoch: 1_767_225_600, nanosecondFraction: 0)))
            #expect(row?.1 == (try Time.Instant(secondsSinceUnixEpoch: 1_767_275_110 + 259_200, nanosecondFraction: 250_000_000)))
            #expect(row?.2 == (try Time.Instant(secondsSinceUnixEpoch: 1_767_275_110 - 259_200, nanosecondFraction: 250_000_000)))
            #expect(row?.3 == "1")
            #expect(joined == "1")
        }
    }
#endif
