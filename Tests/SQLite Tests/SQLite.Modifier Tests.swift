#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Testing
    import Time

    @Suite struct `SQLite.Modifier Tests` {
        private static let date = "%Y-%m-%d %H:%M:%f"

        private static func answers(_ fragments: [ISO.`9075`.`2`.Fragment]) async throws -> [String] {
            let database = try SQLite.Database()
            return try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                var answers: [String] = []
                for fragment in fragments {
                    let row = try #sql("SELECT \(fragment)", as: String?.self).fetch.one(connection)
                    answers.append(row.flatMap(\.self) ?? "null")
                }
                return answers
            }
        }

        @Test func `each modifier moves a date as SQLite does`() async throws {
            let start = SQL.Expression<Time.Instant>("'2024-01-31 10:20:30'")
            let answers = try await Self.answers([
                start(.years(1)).strftime(Self.date).fragment,
                start(.months(1)).strftime(Self.date).fragment,
                start(.days(1)).strftime(Self.date).fragment,
                start(.hours(2)).strftime(Self.date).fragment,
                start(.minutes(-30)).strftime(Self.date).fragment,
                start(.seconds(1.5)).strftime(Self.date).fragment,
                start(.milliseconds(-1_250)).strftime(Self.date).fragment,
                start(.start(of: .day)).strftime(Self.date).fragment,
                start(.start(of: .month)).strftime(Self.date).fragment,
                start(.start(of: .year)).strftime(Self.date).fragment,
                start(.weekday(0)).strftime(Self.date).fragment,
            ])
            #expect(
                answers == [
                    "2025-01-31 10:20:30.000",
                    "2024-03-02 10:20:30.000",
                    "2024-02-01 10:20:30.000",
                    "2024-01-31 12:20:30.000",
                    "2024-01-31 09:50:30.000",
                    "2024-01-31 10:20:31.500",
                    "2024-01-31 10:20:28.750",
                    "2024-01-31 00:00:00.000",
                    "2024-01-01 00:00:00.000",
                    "2024-01-01 00:00:00.000",
                    "2024-02-04 10:20:30.000",
                ]
            )
        }

        @Test func `a month or year past the end of a month is clamped or carried, as asked`() async throws {
            let month = SQL.Expression<Time.Instant>("'2024-01-31 00:00:00'")
            let leap = SQL.Expression<Time.Instant>("'2024-02-29 00:00:00'")
            let answers = try await Self.answers([
                month(.months(1, .floor)).strftime(Self.date).fragment,
                month(.months(1, .ceiling)).strftime(Self.date).fragment,
                leap(.years(1, .floor)).strftime(Self.date).fragment,
                leap(.years(1, .ceiling)).strftime(Self.date).fragment,
            ])
            #expect(
                answers == [
                    "2024-02-29 00:00:00.000",
                    "2024-03-02 00:00:00.000",
                    "2025-02-28 00:00:00.000",
                    "2025-03-01 00:00:00.000",
                ]
            )
        }

        @Test func `modifiers apply in the order written`() async throws {
            let start = SQL.Expression<Time.Instant>("'2024-01-31 10:20:30'")
            let answers = try await Self.answers([
                start(.start(of: .month).days(1)).strftime(Self.date).fragment,
                start(.days(1).start(of: .month)).strftime(Self.date).fragment,
                start(.months(1, .floor).hours(1).minutes(1).seconds(1).milliseconds(1)).strftime(Self.date).fragment,
                start(.years(1).months(1).weekday(0)).strftime(Self.date).fragment,
            ])
            #expect(
                answers == [
                    "2024-01-02 00:00:00.000",
                    "2024-02-01 00:00:00.000",
                    "2024-02-29 11:21:31.001",
                    "2025-03-09 10:20:30.000",
                ]
            )
        }

        @Test func `a date gives each of its components`() async throws {
            let database = try SQLite.Database()
            let date = SQL.Expression<Time.Instant>("'2024-02-29 10:20:30.500'")
            let row = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(
                    """
                    SELECT \(date.year.fragment), \(date.month.fragment), \(date.day.fragment), \(date.hour.fragment), \
                    \(date.minute.fragment), \(date.second.fragment), \(date.weekday.fragment), \
                    \(date.day(of: .month).fragment), \(date.day(of: .year).fragment)
                    """,
                    as: (Int, Int, Int, Int, Int, Int, Int, Int, Int).self
                )
                .fetch.one(connection)
            }
            let components = try #require(row)
            #expect([components.0, components.1, components.2] == [2024, 2, 29])
            #expect([components.3, components.4, components.5] == [10, 20, 30])
            #expect([components.6, components.7, components.8] == [4, 29, 60])
            let fraction = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql("SELECT \(date.fractionalSecond.fragment)", as: Double.self).fetch.one(connection)
            }
            #expect(fraction == 30.5)
        }

        @Test func `a Unix or Julian date is read as that kind, and stays that kind when moved`() async throws {
            let unix = SQL.Expression<SQLite.Instant.Unix>("1700000000")
            let julian = SQL.Expression<SQLite.Instant.Julian>("2460000.5")
            let answers = try await Self.answers([
                unix(.days(1)).strftime(Self.date).fragment,
                julian(.days(1)).strftime(Self.date).fragment,
            ])
            #expect(answers == ["2023-11-15 22:13:20.000", "2023-02-26 00:00:00.000"])
            let database = try SQLite.Database()
            let moved = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql("SELECT \(unix(.hours(1)).fragment), \(julian(.hours(12)).fragment)", as: (Int, Double).self).fetch.one(connection)
            }
            #expect(moved?.0 == 1_700_003_600)
            #expect(moved?.1 == 2_460_001.0)
        }

        @Test func `milliseconds are written in full for every width of integer`() throws {
            let start = SQL.Expression<Time.Instant>("'2024-01-31 10:20:30'")
            func written(_ modifier: SQLite.Modifier) throws -> String { try SQLite().inline(start(modifier).fragment) }
            #expect(try written(.milliseconds(Int8.min)) == "datetime('2024-01-31 10:20:30', '-0.128 seconds', 'subsec')")
            #expect(try written(.milliseconds(UInt8(7))) == "datetime('2024-01-31 10:20:30', '0.007 seconds', 'subsec')")
            #expect(try written(.milliseconds(1_000)) == "datetime('2024-01-31 10:20:30', '1.000 seconds', 'subsec')")
            #expect(try written(.milliseconds(Int64.min)) == "datetime('2024-01-31 10:20:30', '-9223372036854775.808 seconds', 'subsec')")
            #expect(try written(.milliseconds(UInt64.max)) == "datetime('2024-01-31 10:20:30', '18446744073709551.615 seconds', 'subsec')")
        }

        @Test(arguments: [Double.nan, .infinity, -.infinity])
        func `a number of seconds that is not finite is refused when the statement runs`(seconds: Double) async throws {
            let start = SQL.Expression<Time.Instant>("'2024-01-31 10:20:30'")
            await #expect {
                _ = try await Self.answers([start(.seconds(seconds)).strftime(Self.date).fragment])
            } throws: {
                "\($0)".contains("\(seconds) is no number of seconds")
            }
        }
    }
#endif
