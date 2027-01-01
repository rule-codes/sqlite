#if SQL
    import Foundation
    import ISO_9075_3
    import Path
    import SQL
    import SQLite
    import SQLite_SQL
    import SQLite_Test_Support
    import Synchronization
    import Standard_Library_Extensions_Test_Support
    import Testing

    private final class Log: Sendable {
        // SAFETY: the boundary reports from the writer's synchronous commit and rollback hooks; no await inside.
        let events = Mutex<[String]>([])

        func boundary() -> SQLite.Boundary {
            SQLite.Boundary(
                commit: { connection in
                    let count: String
                    do throws(ISO.`9075`.`3`.Error) {
                        count = try Int.row(connection, sql: "SELECT count(*) FROM item").flatMap(\.self).map(String.init) ?? "-"
                    } catch {
                        count = "-"
                    }
                    self.events.withLock { $0.append("commit \(count)") }
                },
                rollback: { self.events.withLock { $0.append("rollback") } }
            )
        }

        func take() -> [String] {
            events.withLock { events in
                defer { events = [] }
                return events
            }
        }
    }

    @Suite(.hang) struct `Boundary Tests` {
        @Test(arguments: [false, true])
        func `a boundary hears each commit after it and each rollback`(file: Bool) async throws {
            let database = try Scratch.database(file: file)
            defer { database.close() }
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "CREATE TABLE item (id INTEGER PRIMARY KEY)")
            }
            let log = Log()
            let boundary = log.boundary()
            database.watch(boundary)

            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "INSERT INTO item DEFAULT VALUES")
            }
            #expect(log.take() == ["commit 1"])

            try await database.withRollback { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "INSERT INTO item DEFAULT VALUES")
            }
            #expect(log.take() == ["rollback"])

            try await database.write { connection in
                try connection.execute(sql: "INSERT INTO item DEFAULT VALUES")
                try connection.savepoint {
                    try connection.execute(sql: "INSERT INTO item DEFAULT VALUES")
                    return .rollback
                }
            }
            #expect(log.take() == ["commit 2"])

            try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "INSERT INTO item DEFAULT VALUES")
                try connection.execute(sql: "INSERT INTO item DEFAULT VALUES")
            }
            #expect(log.take() == ["commit 3", "commit 4"])

            await #expect(throws: (any Swift.Error).self) {
                try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.`3`.Error) in
                    _ = try Int.rows(connection, sql: "INSERT INTO item DEFAULT VALUES RETURNING NULL")
                }
            }
            #expect(log.take() == ["commit 5"])

            try database.write(onCaller: { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "INSERT INTO item DEFAULT VALUES")
            })
            #expect(log.take() == ["commit 6"])

            database.unwatch(boundary)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "INSERT INTO item DEFAULT VALUES")
            }
            #expect(log.take().isEmpty)
        }

        @Test func `a write only to an attached database is heard`() async throws {
            let (path, attached) = (try Scratch.path(), try Scratch.path("attached.sqlite"))
            let database = try Scratch.database(at: path)
            defer { database.close() }
            try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(script: "ATTACH DATABASE '\(attached.string)' AS other")
            }
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "CREATE TABLE item (id INTEGER PRIMARY KEY)")
                try connection.execute(sql: "CREATE TABLE other.entry (id INTEGER PRIMARY KEY)")
            }
            let log = Log()
            database.watch(log.boundary())

            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "INSERT INTO other.entry DEFAULT VALUES")
            }
            #expect(log.take() == ["commit 0"])
        }
    }
#endif
