import Foundation
import ISO_9075_Call_Level_Interface
import Path
import SQLite
import SQLite_SQL
import SQLite_Test_Support
import Synchronization
import Testing

private final class Log: Sendable {
    // swift-linter:disable:next lock without reason
    // REASON: the boundary reports from the writer's synchronous commit and rollback hooks; no await inside.
    let events = Mutex<[String]>([])

    func boundary() -> SQLite.Boundary {
        SQLite.Boundary(
            commit: { connection in
                // swift-linter:disable:next try optional
                // REASON: a count that cannot be read is logged as missing, which the expectation then reports.
                let count = try? Int.fetchOne(connection, sql: "SELECT count(*) FROM item")
                self.events.withLock { $0.append("commit \(count.flatMap(\.self).map(String.init) ?? "-")") }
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

@Suite(.timeLimit(.minutes(1))) struct `Boundary Tests` {
    @Test(arguments: [false, true])
    func `a boundary hears each commit after it and each rollback`(file: Bool) async throws {
        let database = try Scratch.database(file: file)
        defer { database.close() }
        try await database.write { connection throws(ISO.`9075`.Error) in
            try connection.execute(sql: "CREATE TABLE item (id INTEGER PRIMARY KEY)")
        }
        let log = Log()
        let boundary = log.boundary()
        database.watch(boundary)

        try await database.write { connection throws(ISO.`9075`.Error) in
            try connection.execute(sql: "INSERT INTO item DEFAULT VALUES")
        }
        #expect(log.take() == ["commit 1"])

        try await database.withRollback { connection throws(ISO.`9075`.Error) in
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

        try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.Error) in
            try connection.execute(sql: "INSERT INTO item DEFAULT VALUES")
            try connection.execute(sql: "INSERT INTO item DEFAULT VALUES")
        }
        #expect(log.take() == ["commit 3", "commit 4"])

        await #expect(throws: (any Swift.Error).self) {
            try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.Error) in
                _ = try Int.fetchAll(connection, sql: "INSERT INTO item DEFAULT VALUES RETURNING NULL")
            }
        }
        #expect(log.take() == ["commit 5"])

        try database.write(onCaller: { connection throws(ISO.`9075`.Error) in
            try connection.execute(sql: "INSERT INTO item DEFAULT VALUES")
        })
        #expect(log.take() == ["commit 6"])

        database.unwatch(boundary)
        try await database.write { connection throws(ISO.`9075`.Error) in
            try connection.execute(sql: "INSERT INTO item DEFAULT VALUES")
        }
        #expect(log.take().isEmpty)
    }

    @Test func `a write only to an attached database is heard`() async throws {
        let (path, attached) = (try Scratch.path(), try Scratch.path("attached.sqlite"))
        let database = try Scratch.database(at: path)
        defer { database.close() }
        try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.Error) in
            try connection.execute(script: "ATTACH DATABASE '\(attached.string)' AS other")
        }
        try await database.write { connection throws(ISO.`9075`.Error) in
            try connection.execute(sql: "CREATE TABLE item (id INTEGER PRIMARY KEY)")
            try connection.execute(sql: "CREATE TABLE other.entry (id INTEGER PRIMARY KEY)")
        }
        let log = Log()
        database.watch(log.boundary())

        try await database.write { connection throws(ISO.`9075`.Error) in
            try connection.execute(sql: "INSERT INTO other.entry DEFAULT VALUES")
        }
        #expect(log.take() == ["commit 0"])
    }
}
