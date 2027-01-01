#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Table
    private struct Reading {
        let id: Int
        var value = 0
    }

    @Table
    private struct Source {
        let id: Int
        var reading: Int
        var origin: String?
    }

    @Suite(.hang) struct `Column Tests` {
        @Suite struct Integration {
            let database: SQLite.Database

            init() async throws {
                database = try SQLite.Database()
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql(#"CREATE TABLE "reading" ("id" INTEGER PRIMARY KEY, "value" INTEGER NOT NULL)"#).execute(connection)
                    try #sql(#"CREATE TABLE "source" ("id" INTEGER PRIMARY KEY, "reading" INTEGER NOT NULL, "origin" TEXT)"#).execute(connection)
                    try Reading.insert { Reading(id: 7, value: 3) }.execute(connection)
                    try Source.insert { Source(id: 1, reading: 7, origin: "a") }.execute(connection)
                }
            }
        }
    }

    extension `Column Tests`.Integration {
        @Test func `fetched and converted in one chain keeps its value`() async throws {
            let maximum = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                return try Reading.select { $0.id.max() }.fetch.one(connection).flatMap { $0 }.map(Int64.init)
            }
            #expect(maximum == 7)
        }

        @Test func `selected from a join and converted in one chain keeps its value`() async throws {
            let maximum = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                return try Reading.join(Source.all) { $0.id.eq($1.reading) }
                    .where { _, source in source.origin.eq("a") }
                    .select { reading, _ in reading.id.max() }.fetch.one(connection).flatMap { $0 }.map(Int64.init)
            }
            #expect(maximum == 7)
        }

        @Test func `a single returned column is its value`() async throws {
            let id = try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                func insert(_ value: Int, _ connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Int {
                    try Reading.insert { Reading.Draft(value: value) }.returning(\.id).fetch.one(connection)!
                }
                return try insert(4, connection)
            }
            #expect(id == 8)
        }

        @Test func `fetched first keeps its value`() async throws {
            let maximum = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try Reading.select { $0.id.max() }.fetch.one(connection)
            }
            #expect(maximum == 7)
        }
    }
#endif
