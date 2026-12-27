#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Dependency
    import ISO_9075_3
    import Observation
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_Dependency
    import SQLite_SQL
    import Testing

    @Table
    private struct Word: Equatable {
        let id: Int
        var text: String
        var list: String?
    }

    extension Allocations {
        @MainActor
        @Test(.timeLimit(.minutes(1)))
        func `a store starts on the default database`() async throws {
            let database = try SQLite.Database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(script: #"CREATE TABLE "word" ("id" INTEGER PRIMARY KEY, "text" TEXT NOT NULL, "list" TEXT); INSERT INTO "word" VALUES (1, 'a', NULL)"#)
            }
            let statement = SQL.Expression("SELECT 1", as: Int.self)
            let words = Word.where { $0.id.eq(1) }
            let identifiers = Word.select(\.id)
            withDependencies {
                $0.defaultDatabase = SQLite.Database.Opening(database)
            } operation: {
                Self.record("Dependency.Values.defaultDatabase", expected: 0) { Benchmark.consume(Dependency.Context.current.defaultDatabase) }
                Self.record("SQLite.Observed.All.init(wrappedValue: [Element], _: some SQL::SQL.Statement<QueryValue>, scheduling: SQLite.Scheduler)", expected: 38) {
                    Benchmark.consume(SQLite.Observed.All(statement))
                }
                Self.record("SQLite.Observed.All.init(wrappedValue:)", expected: 65) { Benchmark.consume(SQLite.Observed.All<Word>()) }
                Self.record("SQLite.Observed.All.init(wrappedValue:scheduling:)", expected: 65) { Benchmark.consume(SQLite.Observed.All<Word>(scheduling: .immediate)) }
                Self.record("SQLite.Observed.All.init(wrappedValue:sectionBy:scheduling:)", expected: 99) { Benchmark.consume(SQLite.Observed.All<Word>(sectionBy: { $0.list })) }
                Self.record("SQLite.Observed.All.init(wrappedValue: [Element], _: S, scheduling: SQLite.Scheduler)", expected: 72) { Benchmark.consume(SQLite.Observed.All<Word>(words)) }
                Self.record("SQLite.Observed.All.init(wrappedValue: [Element], _: S, sectionBy: (Element.Definition) -> SQL.Sectioning<String?>, scheduling: SQLite.Scheduler)", expected: 105) {
                    Benchmark.consume(SQLite.Observed.All<Word>(words, sectionBy: { $0.list }))
                }
                Self.record(
                    "SQLite.Observed.All.init(wrappedValue: [Element], _: SQL.Select<QueryValue, From, ()>, sectionBy: (From.Definition) -> SQL.Sectioning<String?>, scheduling: SQLite.Scheduler)",
                    expected: 90
                ) { Benchmark.consume(SQLite.Observed.All(identifiers, sectionBy: { $0.list })) }
                Self.record("SQLite.Observed.One.init(wrappedValue: Value, _: some SQL::SQL.Statement<QueryValue>, scheduling: SQLite.Scheduler)", expected: 35) {
                    Benchmark.consume(SQLite.Observed.One(wrappedValue: 0, statement))
                }
                Self.record("SQLite.Observed.One.init(wrappedValue: Wrapped?, _: some SQL::SQL.Statement<QueryValue>, scheduling: SQLite.Scheduler)", expected: 35) {
                    Benchmark.consume(SQLite.Observed.One<Int?>(wrappedValue: nil, statement))
                }
            }
        }
    }
#endif
