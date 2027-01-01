#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Table("reading")
    private struct Reading: Equatable {
        let id: Int
    }

    private struct Enough: Swift.Error, Equatable {}

    private final class Tally {
        var decoded = 0
    }

    @Suite(.hang) struct `SQLite.Connection Row Tests` {
        private static let overflowing = ISO.`9075`.`2`.Fragment(
            stringLiteral: #"SELECT CASE WHEN "id" < 3 THEN "id" ELSE abs(-9223372036854775808) END FROM "reading" ORDER BY "id""#
        )

        private static func database() async throws(ISO.`9075`.`3`.Error) -> SQLite.Database {
            let database = try Scratch.database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(script: #"CREATE TABLE "reading" ("id" INTEGER PRIMARY KEY)"#)
                try connection.execute(script: #"INSERT INTO "reading" VALUES (1), (2), (3)"#)
            }
            return database
        }

        @Test func `each decoded row is visited in order`() async throws {
            let database = try await Self.database()
            let seen = try await database.read { connection in
                var seen: [ISO.`9075`.`2`.Value] = []
                try connection.fetchEach(#"SELECT "id" FROM "reading" ORDER BY "id""#) { row throws(ISO.`9075`.`3`.Error) in
                    try row.value(at: 0)
                } body: { value in
                    seen.append(value)
                    return .proceed
                }
                return seen
            }
            #expect(seen == [.int(1), .int(2), .int(3)])
        }

        @Test func `a read that stops does not step the rest, and the statement runs again from the start`() async throws {
            let database = try await Self.database()
            let counts = try await database.read { connection in
                let tally = Tally()
                for _ in 0..<2 {
                    try connection.fetchEach(Self.overflowing) { row throws(ISO.`9075`.`3`.Error) in
                        tally.decoded += 1
                        return try row.value(at: 0)
                    } body: { _ in
                        .stop
                    }
                }
                return tally.decoded
            }
            #expect(counts == 2)
            await #expect(throws: (any Swift.Error).self) {
                try await database.read { connection in
                    try connection.fetchEach(Self.overflowing) { row throws(ISO.`9075`.`3`.Error) in
                        try row.value(at: 0)
                    } body: { _ in
                        .proceed
                    }
                }
            }
        }

        @Test func `the body's own error reaches the caller with its type, and the next read works`() async throws {
            let database = try await Self.database()
            let count = try await database.read { connection in
                do throws(ISO.`9075`.`3`.Failure<Enough>) {
                    try connection.fetchEach(#"SELECT "id" FROM "reading""#) { row throws(ISO.`9075`.`3`.Error) in
                        try row.value(at: 0)
                    } body: { _ throws(Enough) in
                        throw Enough()
                    }
                    Issue.record("the body's error did not come out")
                } catch {
                    #expect(error == .body(Enough()))
                }
                return try Reading.fetch.count(connection)
            }
            #expect(count == 3)
        }

        @Test func `a typed statement visits its rows and stops`() async throws {
            let database = try await Self.database()
            let seen = try await database.read { connection in
                var seen: [Int] = []
                try Reading.order(by: \.id).fetch.each(connection) { reading in
                    seen.append(reading.id)
                    return reading.id < 2 ? .proceed : .stop
                }
                try Reading.order(by: \.id).select(\.id).fetch.each(connection) { id in
                    seen.append(id)
                    return .stop
                }
                return seen
            }
            #expect(seen == [1, 2, 1])
        }

        @Test func `a cancelled task stops the read at the next row`() async throws {
            let database = try await Self.database()
            let task = Task {
                try await database.read { connection in
                    var seen = 0
                    do throws(ISO.`9075`.`3`.Failure<Never>) {
                        try connection.fetchEach(#"SELECT "id" FROM "reading""#) { row throws(ISO.`9075`.`3`.Error) in
                            try row.value(at: 0)
                        } body: { _ in
                            seen += 1
                            unsafe withUnsafeCurrentTask { unsafe $0?.cancel() }
                            return .proceed
                        }
                    } catch {
                        #expect(seen == 1)
                        throw error
                    }
                }
            }
            await #expect(throws: (any Swift.Error).self) { try await task.value }
        }

        @Test func `a write in the same connection is refused while rows are read, and allowed after`() async throws {
            let database = try await Self.database()
            let count = try await database.write { connection in
                try connection.fetchEach(#"SELECT "id" FROM "reading""#) { row throws(ISO.`9075`.`3`.Error) in
                    try row.value(at: 0)
                } body: { _ in
                    #expect(throws: ISO.`9075`.`3`.Error.self) { try connection.execute(#"DELETE FROM "reading""#) }
                    return .stop
                }
                _ = try connection.execute(#"INSERT INTO "reading" VALUES (4)"#)
                return try Reading.fetch.count(connection)
            }
            #expect(count == 4)
        }

        @Test func `a write that returns rows is finished when its read stops early`() async throws {
            let database = try await Self.database()
            let count = try await database.write { connection in
                try connection.fetchEach(#"UPDATE "reading" SET "id" = "id" + 10 RETURNING "id""#) { row throws(ISO.`9075`.`3`.Error) in
                    try row.value(at: 0)
                } body: { _ in
                    .stop
                }
                return try connection.fetchAll(#"SELECT count(*) FROM "reading" WHERE "id" > 10"#) { row throws(ISO.`9075`.`3`.Error) in
                    try row.value(at: 0)
                }
            }
            #expect(count == [.int(3)])
        }
    }
#endif
