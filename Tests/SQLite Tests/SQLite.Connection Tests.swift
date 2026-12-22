import ISO_9075_Call_Level_Interface
import SQL
import SQL_Macros
import SQLite
import SQLite_SQL
import Testing

@Table
private struct Word: Equatable {
    let id: Int
    var text: String
}

private struct Stopped: Swift.Error, Equatable {}

@Suite(.timeLimit(.minutes(1))) struct `SQLite.Connection Tests` {
    private static let table = #"CREATE TABLE "word" ("id" INTEGER PRIMARY KEY, "text" TEXT NOT NULL)"#

    private static func database() async throws(ISO.`9075`.Error) -> SQLite.Database {
        let database = try Scratch.database()
        try await database.write { connection throws(ISO.`9075`.Error) in
            try connection.execute(script: Self.table)
            try connection.execute(script: #"INSERT INTO "word" VALUES (1, 'a'), (2, 'b'), (3, 'b')"#)
        }
        return database
    }

    @Test func `an opening database reads, writes and rolls back bodies of any error`() async throws {
        let opening = SQLite.Database.Opening { () async throws(ISO.`9075`.Error) -> SQLite.Database in
            try await Self.database()
        }
        await #expect(throws: Stopped.self) {
            try await opening.read { (_: borrowing SQLite.Connection) throws -> Int in throw Stopped() }
        }
        try await opening.withRollback { (connection: borrowing SQLite.Connection) throws in
            try connection.execute(script: #"DELETE FROM "word""#)
        }
        let count = try await opening.read { (connection: borrowing SQLite.Connection) throws in
            try Word.fetch.count(connection)
        }
        #expect(count == 3)
    }

    @Test func `a find that finds nothing says so`() async throws {
        let database = try await Self.database()
        await #expect(throws: (any Swift.Error).self) {
            try await database.read { connection throws(ISO.`9075`.Error) in try Word.find(connection, key: 9) }
        }
    }

    @Test func `rows are grouped into sections`() async throws {
        let database = try await Self.database()
        let sections = try await database.read { connection throws(ISO.`9075`.Error) in
            (
                try Word.all.sections(connection, by: \.text).map(\.count),
                try Word.all.sections(connection, by: { $0.text }).map(\.count),
                try Word.order(by: \.id).sections(connection, by: \.text).map(\.count),
                try Word.select(\.id).sections(connection, by: { $0.text }).map(\.count),
                try Word.where { $0.id.eq(1) }.sections(connection, by: \.text).map(\.count)
            )
        }
        #expect(sections.0 == [1, 2])
        #expect(sections.1 == [1, 2])
        #expect(sections.2 == [1, 2])
        #expect(sections.3 == [1, 2])
        #expect(sections.4 == [1])
    }

    @Test func `a vacuum into a folder that is not there fails`() async throws {
        let database = try await Self.database()
        let path = try Scratch.path()
        try await database.vacuum(into: path)
        await #expect(throws: SQLite.Error.self) { try await database.vacuum(into: path) }
    }
}
