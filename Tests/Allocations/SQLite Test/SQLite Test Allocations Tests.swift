#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import SQL
    import SQLite
    import SQLite_SQL
    import SQLite_Test
    import Snapshot
    import Testing

    extension Allocations {
        @Test
        func `a strategy of rows is made`() throws {
            typealias Rows = Snapshot.Strategy<SQL.Expression<Int>, Swift.String>
            let database = try SQLite.Database()
            Self.record("Snapshot.Strategy.rows(in:drawing:)", expected: 3) { Benchmark.consume(Rows.rows(in: database)) }
            Self.record("Snapshot.Strategy.rows(writing:drawing:)", expected: 3) { Benchmark.consume(Rows.rows(writing: database)) }
        }
    }
#endif
