#if SQL
    import ISO_9075_3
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
            configuration.prepare { connection throws(ISO.`9075`.`3`.Error) in
                connection.add(function: $doubled)
                connection.add(function: $added)
                connection.add(function: $weighed)
            }
            let database = try Scratch.database(configuration: configuration)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "entry" ("id" INTEGER PRIMARY KEY, "amount" INTEGER NOT NULL, "label" TEXT NOT NULL)"#)
                    .execute(connection)
                try #sql(#"INSERT INTO "entry" VALUES (1, 3, 'c'), (2, 1, 'a'), (3, 1, 'a')"#).execute(connection)
            }
            return database
        }

        @Test func `a scalar function is called in a selection`() async throws {
            let database = try await Self.database()
            let answer = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try Entry.order(by: \.id).select { $doubled($0.amount) }.fetch.all(connection)
            }
            #expect(answer == [6, 2, 2])
        }

        @Test func `an aggregate takes distinct values, a condition and an order`() async throws {
            let database = try await Self.database()
            let answers = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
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
            let answers = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                (
                    try Entry.select { $weighed($0.amount, $0.label, filter: $0.id.eq(1)) }.fetch.one(connection),
                    try Entry.select { $weighed($0.amount, $0.label, order: $0.id.desc()) }.fetch.one(connection)
                )
            }
            #expect(answers.0 == "c3")
            #expect(answers.1 == "a1a1c3")
        }

        private static func scalar<F: SQLite.Function.Scalar<Int, Int>>(_ function: F) -> some SQL.Query.Expression<Int> {
            function(Entry.columns.amount)
        }

        private static func aggregate<F: SQLite.Function.Aggregate<Int, Int>>(
            _ function: F
        ) -> (some SQL.Query.Expression<Int>, some SQL.Query.Expression<Int>) {
            (
                function(Entry.columns.amount, duplicates: .removed),
                function(Entry.columns.amount, duplicates: .kept, order: Entry.columns.id)
            )
        }

        private static func pair<F: SQLite.Function.Aggregate<(Int, String), String>>(
            _ function: F
        ) -> (some SQL.Query.Expression<String>, some SQL.Query.Expression<String>) {
            (
                #sql("\(function(Entry.columns.amount, Entry.columns.label, filter: Entry.columns.id.eq(1)))", as: String.self),
                #sql("\(function(Entry.columns.amount, Entry.columns.label, order: Entry.columns.id.desc()))", as: String.self)
            )
        }

        @Test func `a function held as its protocol is called the same way`() async throws {
            let database = try await Self.database()
            let answers = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                let sums = Self.aggregate($added)
                let labels = Self.pair($weighed)
                return (
                    try Entry.order(by: \.id).select { _ in Self.scalar($doubled) }.fetch.all(connection),
                    try Entry.select { _ in sums.0 }.fetch.one(connection),
                    try Entry.select { _ in sums.1 }.fetch.one(connection),
                    try Entry.select { _ in labels.0 }.fetch.one(connection),
                    try Entry.select { _ in labels.1 }.fetch.one(connection)
                )
            }
            #expect(answers.0 == [6, 2, 2])
            #expect(answers.1 == 4)
            #expect(answers.2 == 5)
            #expect(answers.3 == "c3")
            #expect(answers.4 == "a1a1c3")
        }

        @Test func `a function of an object that is gone fails the call`() async throws {
            var configuration = SQLite.Configuration()
            configuration.prepare { connection throws(ISO.`9075`.`3`.Error) in
                let owner = Owner()
                connection.add(function: owner.$owned)
            }
            let database = try Scratch.database(configuration: configuration)
            await #expect(throws: (any Swift.Error).self) {
                try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql(#"SELECT "owned"()"#, as: Int.self).fetch.one(connection)
                }
            }
        }
    }
#endif
