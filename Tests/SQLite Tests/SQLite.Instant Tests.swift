#if SQL
    import IETF_RFC_9562
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Testing
    import Time

    @Table
    private struct Moment {
        @Column(as: SQLite.Instant.Unix.self)
        var unix: Time.Instant
        @Column(as: SQLite.Instant.Julian.self)
        var julian: Time.Instant
        @Column(as: SQLite.Identifier.Bytes.self)
        var bytes: IETF.RFC.`9562`.UUID
    }

    private struct Written: Codable, Equatable {
        var unix: String
        var julian: String
        var bytes: String
    }

    @Suite struct `SQLite.Instant Tests` {
        private func answer(_ fragment: ISO.`9075`.`2`.Fragment) async throws -> String? {
            let database = try SQLite.Database()
            return try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql("SELECT CAST(\(fragment) AS TEXT)", as: String?.self).fetch.one(connection).flatMap(\.self)
            }
        }

        @Test func `now is read as each kind of date`() async throws {
            let text: _ModifiedDate<Time.Instant> = .now
            let unix: _ModifiedDate<SQLite.Instant.Unix> = .now
            let julian: _ModifiedDate<SQLite.Instant.Julian> = .now
            #expect(try await answer("\(text.fragment) > '2026'") == "1")
            #expect(try await answer("\(unix.fragment) > 1700000000") == "1")
            #expect(try await answer("\(julian.fragment) > 2460000") == "1")
        }

        @Test func `dates and identifiers are read back from the JSON of their row`() async throws {
            let database = try SQLite.Database()
            let answer = try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "moment" ("unix" INTEGER, "julian" REAL, "bytes" BLOB)"#).execute(connection)
                try #sql(#"INSERT INTO "moment" VALUES (86400, 2440588.5, x'a0eebc999c0b4ef8bb6d6bb9bd380a11')"#)
                    .execute(connection)
                let columns = Moment.columns
                return try #sql(
                    "SELECT json_object('unix', \(SQLite.Instant.Unix._queryFragment(jsonEncoding: columns.unix.fragment)), 'julian', \(SQLite.Instant.Julian._queryFragment(jsonEncoding: columns.julian.fragment)), 'bytes', \(SQLite.Identifier.Bytes._queryFragment(jsonEncoding: columns.bytes.fragment))) FROM \(Moment.self)",
                    as: SQLite.JSON.Representation<Written>.self
                )
                .fetch.one(connection)
            }
            #expect(answer == Written(unix: "1970-01-02 00:00:00", julian: "1970-01-02 00:00:00.000", bytes: "a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11"))
        }

        @Test func `a date read out of JSON is turned back into its storage`() async throws {
            #expect(try await answer(SQLite.Instant.Unix._queryFragment(jsonDecoding: "'1970-01-02 00:00:00'")) == "86400")
            #expect(try await answer(SQLite.Instant.Julian._queryFragment(jsonDecoding: "'1970-01-02 00:00:00'")) == "2440588.5")
        }

        @Test func `a date or an identifier is cast with its affinity`() async throws {
            let digits: SQL.Expression<String> = SQL.Expression("'7'")
            #expect(try await answer("typeof(\(digits.cast(as: SQLite.Instant.Unix.self).fragment))") == "integer")
            #expect(try await answer("typeof(\(digits.cast(as: SQLite.Instant.Julian.self).fragment))") == "real")
            #expect(try await answer("typeof(\(digits.cast(as: SQLite.Identifier.Bytes.self).fragment))") == "blob")
            #expect(try await answer("typeof(\(digits.cast(as: SQLite.Identifier.Uppercased.self).fragment))") == "text")
        }

        @Test(arguments: ["1e300", "-1e300", "9e999", "-9e999"])
        func `a Julian day that no instant can hold is refused`(day: String) async throws {
            let database = try SQLite.Database()
            await #expect {
                _ = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql("SELECT \(raw: day)", as: SQLite.Instant.Julian.self).fetch.one(connection)
                }
            } throws: {
                "\($0)".contains("as a Julian day")
            }
        }

        @Test func `a Julian day is read to the instant it names, before the epoch as after it`() async throws {
            let database = try SQLite.Database()
            let instants = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql("VALUES (2440587.5), (2440587.75), (2440587.25), (2440586.5)", as: SQLite.Instant.Julian.self).fetch.all(connection)
            }
            #expect(instants.map(\.seconds) == [0, 21_600, -21_600, -86_400])
            #expect(instants.map(\.nanoseconds) == [0, 0, 0, 0])
        }

        @Test func `the data version is read`() async throws {
            let database = try SQLite.Database()
            let version = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try SQLite.Pragma.Version.Data.get.fetch.one(connection)
            }
            #expect(version != nil)
        }
    }
#endif
