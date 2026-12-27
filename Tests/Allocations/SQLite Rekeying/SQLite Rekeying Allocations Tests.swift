#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_9562
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_Rekeying
    import SQLite_SQL
    import Testing

    @Table
    private struct Parent {
        let id: IETF.RFC.`9562`.UUID
        var title: String
    }

    @DatabaseFunction
    private func uuid() -> IETF.RFC.`9562`.UUID { .random() }

    extension Allocations {
        @Test(.timeLimit(.minutes(1)))
        func `integer keys become UUIDs`() async throws {
            let database = try SQLite.Database()
            try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.`3`.Error) in
                connection.add(function: $uuid)
                try connection.execute(script: #"PRAGMA foreign_keys = OFF; CREATE TABLE "parent" ("id" INTEGER PRIMARY KEY, "title" TEXT NOT NULL) STRICT"#)
                try connection.execute(script: #"INSERT INTO "parent" VALUES (1, 'a')"#)
                Self.record("SQLite.Rekeying.run(_:primaryKeys:uniqueness:)", expected: 2446) {
                    do throws(ISO.`9075`.`3`.Failure<SQLite.Rekeying.Error>) {
                        try connection.savepoint { () throws(SQLite.Rekeying.Error) in
                            try SQLite.Rekeying.run(connection, primaryKeys: Parent.self)
                            return .rollback
                        }
                    } catch { Issue.record(error) }
                }
                Self.record("SQLite.Rekeying.run(_:primaryKeys:uniqueness:uuid:)", expected: 2468) {
                    do throws(ISO.`9075`.`3`.Failure<SQLite.Rekeying.Error>) {
                        try connection.savepoint { () throws(SQLite.Rekeying.Error) in
                            try SQLite.Rekeying.run(connection, primaryKeys: Parent.self, uuid: $uuid)
                            return .rollback
                        }
                    } catch { Issue.record(error) }
                }
            }
        }
    }
#endif
