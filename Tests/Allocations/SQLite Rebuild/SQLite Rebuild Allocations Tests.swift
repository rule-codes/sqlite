#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import ISO_9075_3
    import SQL
    import SQLite
    import SQLite_Rebuild
    import SQLite_SQL
    import Testing

    extension Allocations {
        @Test(.timeLimit(.minutes(1)))
        func `a table is rebuilt`() async throws {
            let database = try SQLite.Database()
            let rebuild = SQLite.Rebuild("word", as: #"("id" INTEGER PRIMARY KEY, "text" TEXT NOT NULL) STRICT"#)
            try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(script: #"PRAGMA foreign_keys = OFF; CREATE TABLE "word" ("id" INTEGER PRIMARY KEY, "text" TEXT NOT NULL)"#)
                Self.record("SQLite.Connection.rebuild(_:)", expected: 1560) {
                    do throws(SQLite.Rebuild.Error) { try connection.rebuild([rebuild]) } catch { Issue.record(error) }
                }
            }
        }
    }
#endif
