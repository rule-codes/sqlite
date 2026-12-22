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

@Suite struct `SQLite.Connection Scope Tests` {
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

#if Observation
    @MainActor
    @Suite struct `SQLite.Observed Forms Tests` {
        private static func database() async throws -> SQLite.Database {
            let database = try SQLite.Database()
            try await database.write { connection throws(ISO.`9075`.Error) in
                try connection.execute(script: #"CREATE TABLE "word" ("id" INTEGER PRIMARY KEY, "text" TEXT NOT NULL)"#)
                try connection.execute(script: #"INSERT INTO "word" VALUES (1, 'a'), (2, 'b'), (3, 'b')"#)
            }
            return database
        }

        @Test func `each form of a fetched list reads its statement`() async throws {
            let database = try await Self.database()
            let none = SQLite.Observed.All<Word>(wrappedValue: [])
            let ids = SQLite.Observed.All<Int>(Word.order(by: \.id).select(\.id), database: database)
            let table = SQLite.Observed.All<Word>(database: database)
            let sectioned = SQLite.Observed.All<Word>(sectionBy: { _ in SQL.Expression<String?>(#""word"."text""#) }, database: database)
            let selected = SQLite.Observed.All<Word>(Word.where { $0.id.eq(1) }, database: database)
            let both = SQLite.Observed.All<Word>(Word.where { $0.id.eq(2) }, sectionBy: { _ in SQL.Expression<String?>(#""word"."text""#) }, database: database)
            let texts = SQLite.Observed.All<Int>(Word.select(\.id), sectionBy: { _ in SQL.Expression<String?>(#""word"."text""#) }, database: database)
            #expect(none.wrappedValue.isEmpty)
            #expect(ids.wrappedValue == [1, 2, 3])
            #expect(table.wrappedValue.count == 3)
            #expect(sectioned.sections.count == 2)
            #expect(selected.wrappedValue.map(\.id) == [1])
            #expect(both.sections.count == 1)
            #expect(texts.sections.count == 2)
        }

        @Test func `a fetched value reads its request`() async throws {
            let held = SQLite.Fetch(wrappedValue: ["kept"])
            #expect(held.wrappedValue == ["kept"])
        }

        @Test func `a subscription that is cancelled stops its task`() async throws {
            let database = try await Self.database()
            let store = SQLite.Observed.Store<[Int].Sections<String?>>(value: [Int].Sections(elements: [], sectionName: nil))
            let subscription = try await store.load(Word.select(\.id), database: database)
            let following = Task { try await subscription.task }
            await Task.yield()
            subscription.cancel()
            following.cancel()
            await #expect(throws: (any Swift.Error).self) { try await following.value }
        }

        @Test func `a sectioned list loads through its statement`() async throws {
            let database = try await Self.database()
            let store = SQLite.Observed.Store<[Word].Sections<String?>>(value: [Word].Sections(elements: [], sectionName: nil))
            try await store.load(Word.all.select(), sectionBy: SQL.Sectioning(SQL.Expression<String?>(#""word"."text""#)), database: database)
            #expect(store.value.count == 2)
            let other = SQLite.Observed.Store<[Int].Sections<String?>>(value: [Int].Sections(elements: [], sectionName: nil))
            try await other.load(Word.select(\.id), sectionBy: SQL.Sectioning(SQL.Expression<String?>(#""word"."text""#)), database: database)
            #expect(other.value.count == 2)
        }
    }
#endif
