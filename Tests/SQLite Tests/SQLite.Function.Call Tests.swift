import ISO_9075_Call_Level_Interface
import SQL
import SQL_Macros
import SQLite
import SQLite_SQL
import Testing

@Table
private struct Entry {
    let id: Int
    var amount: Int
    var label: String
}

@DatabaseFunction
private func doubled(_ number: Int) -> Int {
    number * 2
}

@DatabaseFunction
private func added(_ values: some Swift.Sequence<Int>) -> Int {
    values.reduce(0, +)
}

@DatabaseFunction
private func weighed(_ values: some Swift.Sequence<(Int, String)>) -> String {
    values.map { "\($0.1)\($0.0)" }.joined()
}

private final class Owner {
    @DatabaseFunction
    func owned() -> Int { 7 }
}

@Suite struct `SQLite.Function.Call Tests` {
    private static func database() async throws -> SQLite.Database {
        var configuration = SQLite.Configuration()
        configuration.prepare { connection throws(ISO.`9075`.Error) in
            connection.add(function: $doubled)
            connection.add(function: $added)
            connection.add(function: $weighed)
        }
        let database = try Scratch.database(configuration: configuration)
        try await database.write { connection throws(ISO.`9075`.Error) in
            try #sql(#"CREATE TABLE "entry" ("id" INTEGER PRIMARY KEY, "amount" INTEGER NOT NULL, "label" TEXT NOT NULL)"#)
                .execute(connection)
            try #sql(#"INSERT INTO "entry" VALUES (1, 3, 'c'), (2, 1, 'a'), (3, 1, 'a')"#).execute(connection)
        }
        return database
    }

    @Test func `a scalar function is called in a selection`() async throws {
        let database = try await Self.database()
        let answer = try await database.read { connection throws(ISO.`9075`.Error) in
            try Entry.order(by: \.id).select { $doubled($0.amount) }.fetch.all(connection)
        }
        #expect(answer == [6, 2, 2])
    }

    @Test func `an aggregate takes distinct values, a condition and an order`() async throws {
        let database = try await Self.database()
        let answers = try await database.read { connection throws(ISO.`9075`.Error) in
            (
                try Entry.select { $added($0.amount, duplicates: .removed) }.fetch.one(connection),
                try Entry.select { $added($0.amount, order: $0.id, filter: $0.id.eq(1)) }.fetch.one(connection)
            )
        }
        #expect(answers.0 == 4)
        #expect(answers.1 == 3)
    }

    @Test func `an aggregate of two arguments takes a condition and an order`() async throws {
        let database = try await Self.database()
        let answers = try await database.read { connection throws(ISO.`9075`.Error) in
            (
                try Entry.select { $weighed($0.amount, $0.label, filter: $0.id.eq(1)) }.fetch.one(connection),
                try Entry.select { $weighed($0.amount, $0.label, order: $0.id.desc()) }.fetch.one(connection)
            )
        }
        #expect(answers.0 == "c3")
        #expect(answers.1 == "a1a1c3")
    }

    @Test func `a function of an object that is gone fails the call`() async throws {
        var configuration = SQLite.Configuration()
        configuration.prepare { connection throws(ISO.`9075`.Error) in
            let owner = Owner()
            connection.add(function: owner.$owned)
        }
        let database = try Scratch.database(configuration: configuration)
        await #expect(throws: (any Swift.Error).self) {
            try await database.read { connection throws(ISO.`9075`.Error) in
                try #sql(#"SELECT "owned"()"#, as: Int.self).fetch.one(connection)
            }
        }
    }
}
