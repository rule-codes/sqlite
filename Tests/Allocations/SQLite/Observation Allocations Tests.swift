#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import ISO_9075_2
    import ISO_9075_3
    import Observation
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_Handle_Error
    import SQLite_SQL
    import Testing

    extension Allocations {
        @MainActor
        @Test(.timeLimit(.minutes(1)))
        func `a store starts empty`() async throws {
            let fetch = SQLite.Fetch(wrappedValue: 0)
            let all = SQLite.Observed.All<Int>(wrappedValue: [])
            let one = SQLite.Observed.One(wrappedValue: 0)
            let store = SQLite.Observed.Store(value: 0)
            Self.record("SQLite.Fetch.init(wrappedValue:)", expected: 3) { Benchmark.consume(SQLite.Fetch(wrappedValue: 0)) }
            Self.record("SQLite.Fetch.wrappedValue", expected: 2) { Benchmark.consume(fetch.wrappedValue) }
            Self.record("SQLite.Observed.All.init(wrappedValue:)", expected: 3) { Benchmark.consume(SQLite.Observed.All<Int>(wrappedValue: [])) }
            Self.record("SQLite.Observed.All.wrappedValue", expected: 2) { Benchmark.consume(all.wrappedValue) }
            Self.record("SQLite.Observed.All.sections", expected: 2) { Benchmark.consume(all.sections) }
            Self.record("SQLite.Observed.One.init(wrappedValue:)", expected: 3) { Benchmark.consume(SQLite.Observed.One(wrappedValue: 0)) }
            Self.record("SQLite.Observed.One.wrappedValue", expected: 2) { Benchmark.consume(one.wrappedValue) }
            Self.record("SQLite.Observed.Store.init(value:)", expected: 3) { Benchmark.consume(SQLite.Observed.Store(value: 0)) }
            Self.record("SQLite.Observed.Store.value", expected: 2) { Benchmark.consume(store.value) }
            Self.record("SQLite.Observed.Store.failure", expected: 2) { Benchmark.consume(store.failure) }
            Self.record("SQLite.Observed.Store.isLoading", expected: 2) { Benchmark.consume(store.isLoading) }
            Self.record("SQLite.Observed.Store.cancel()", expected: 2) { Benchmark.consume(store.cancel()) }
        }

        @MainActor
        @Test(.timeLimit(.minutes(1)))
        func `a store starts on a database`() async throws {
            let database = try await Self.words()
            let statement = SQL.Expression("SELECT 1", as: Int.self)
            let words = Word.where { $0.id.eq(1) }
            let identifiers = Word.select(\.id)
            Self.record("SQLite.Fetch.init(wrappedValue:_:database:scheduling:)", expected: 33) {
                Benchmark.consume(SQLite.Fetch(wrappedValue: 0, Answer(), database: database))
            }
            Self.record("SQLite.Observed.Store.init(value:_:database:scheduling:)", expected: 32) {
                Benchmark.consume(SQLite.Observed.Store(value: 0, Answer(), database: database))
            }
            Self.record(
                "SQLite.Observed.All.init(wrappedValue: [Element], _: some SQL::SQL.Statement<QueryValue>, database: SQLite.Database, scheduling: SQLite.Scheduler)",
                expected: 35
            ) { Benchmark.consume(SQLite.Observed.All(statement, database: database)) }
            Self.record("SQLite.Observed.All.init(wrappedValue:database:scheduling:)", expected: 63) {
                Benchmark.consume(SQLite.Observed.All<Word>(database: database))
            }
            Self.record("SQLite.Observed.All.init(wrappedValue:sectionBy:database:scheduling:)", expected: 97) {
                Benchmark.consume(SQLite.Observed.All<Word>(sectionBy: { $0.list }, database: database))
            }
            Self.record(
                "SQLite.Observed.All.init(wrappedValue: [Element], _: S, database: SQLite.Database, scheduling: SQLite.Scheduler)",
                expected: 70
            ) { Benchmark.consume(SQLite.Observed.All<Word>(words, database: database)) }
            Self.record(
                "SQLite.Observed.All.init(wrappedValue: [Element], _: S, sectionBy: (Element.Definition) -> SQL.Sectioning<String?>, database: SQLite.Database, scheduling: SQLite.Scheduler)",
                expected: 103
            ) { Benchmark.consume(SQLite.Observed.All<Word>(words, sectionBy: { $0.list }, database: database)) }
            Self.record(
                "SQLite.Observed.All.init(wrappedValue: [Element], _: SQL.Select<QueryValue, From, ()>, sectionBy: (From.Definition) -> SQL.Sectioning<String?>, database: SQLite.Database, scheduling: SQLite.Scheduler)",
                expected: 88
            ) { Benchmark.consume(SQLite.Observed.All(identifiers, sectionBy: { $0.list }, database: database)) }
            Self.record(
                "SQLite.Observed.One.init(wrappedValue: Value, _: some SQL::SQL.Statement<QueryValue>, database: SQLite.Database, scheduling: SQLite.Scheduler)",
                expected: 33
            ) { Benchmark.consume(SQLite.Observed.One(wrappedValue: 0, statement, database: database)) }
            Self.record(
                "SQLite.Observed.One.init(wrappedValue: Wrapped?, _: some SQL::SQL.Statement<QueryValue>, database: SQLite.Database, scheduling: SQLite.Scheduler)",
                expected: 33
            ) { Benchmark.consume(SQLite.Observed.One<Int?>(wrappedValue: nil, statement, database: database)) }
        }

        @Test(.timeLimit(.minutes(1)))
        func `a store is loaded`() async throws {
            let database = try await Self.words()
            let statement = SQL.Expression("SELECT 1", as: Int.self)
            let identifiers = Word.select(\.id)
            let select = Word.all.select()
            let sectioning = SQL.Sectioning<String?>(Word.columns.list)
            let store = await SQLite.Observed.Store(value: 0)
            let numbers = await SQLite.Observed.All<Int>(wrappedValue: []).projectedValue
            let rows = await SQLite.Observed.All<Word>(wrappedValue: [], database: database).projectedValue
            Self.awaiting("SQLite.Observed.Store.load(_: some SQLite.Request<Value>, database: SQLite.Database, scheduling: SQLite.Scheduler)", expected: 26) {
                Benchmark.consume(try await store.load(Answer(), database: database))
            }
            Self.awaiting("SQLite.Observed.Store.load(_: some SQL::SQL.Statement<QueryValue>, database: SQLite.Database, scheduling: SQLite.Scheduler)", expected: 30) {
                Benchmark.consume(try await numbers.load(statement, database: database))
            }
            Self.awaiting("SQLite.Observed.Store.load(_: SQL.Select<(), Element, ()>, sectionBy: SQL.Sectioning<String?>, database: SQLite.Database, scheduling: SQLite.Scheduler)", expected: 79) {
                Benchmark.consume(try await rows.load(select, sectionBy: sectioning, database: database))
            }
            Self.awaiting("SQLite.Observed.Store.load(_: SQL.Select<QueryValue, From, ()>, sectionBy: SQL.Sectioning<String?>, database: SQLite.Database, scheduling: SQLite.Scheduler)", expected: 71)
            {
                Benchmark.consume(try await numbers.load(identifiers, sectionBy: sectioning, database: database))
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `a subscription is waited for and cancelled`() async throws {
            let database = try await Self.words()
            let store = await SQLite.Observed.Store(value: 0)
            let subscription = try await store.load(Answer(), database: database)
            Self.record("SQLite.Observed.Subscription.cancel()", expected: 0) { Benchmark.consume(subscription.cancel()) }
            Self.record("SQLite.Observed.Subscription.task", expected: 18) {
                let waiting = Task { try await subscription.task }
                waiting.cancel()
                Benchmark.consume(await waiting.result)
            }
        }
    }
#endif
