#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import Cardinal
    import IETF_RFC_4122
    import ISO_9075
    import Order
    import Ordinal
    import SQL
    import SQL_Macros
    import SQLite_SQL
    import Testing
    import Time

    extension Allocations {
        nonisolated(unsafe) static let sqlite6: Swift.Int = 1
        nonisolated(unsafe) static let sqlite7: SQLite.JSON.Representation<Swift.Int> = SQLite.JSON.Representation<Int>(queryOutput: Self.sqlite6)
        nonisolated(unsafe) static let sqlite8: SQLite.JSONB.Representation<Swift.Int> = SQLite.JSONB.Representation<Int>(queryOutput: Self.sqlite6)
        nonisolated(unsafe) static let sqlite9: Swift.Double = 1.5
        nonisolated(unsafe) static let sqlite10: SQLite.Modifier.Unit = SQLite.Modifier.Unit.day

        @Test
        func `SQLite.JSON.Each.Columns.all allocates 19`() {
            Self.record("SQLite.JSON.Each.Columns.all", expected: 19) { Benchmark.consume(SQLite.JSON.Each<SQLite.JSON.Representation<Int>, SQLite.JSON.Representation<Int>>.Columns.all) }
        }

        @Test
        func `SQLite.JSON.Representation.queryBinding allocates 3`() {
            Self.record("SQLite.JSON.Representation.queryBinding", expected: 3) { Benchmark.consume(Self.sqlite7.queryBinding) }
        }

        @Test
        func `SQLite.JSONB.Each.Columns.all allocates 19`() {
            Self.record("SQLite.JSONB.Each.Columns.all", expected: 19) { Benchmark.consume(SQLite.JSONB.Each<SQLite.JSON.Representation<Int>, SQLite.JSON.Representation<Int>>.Columns.all) }
        }

        @Test
        func `SQLite.JSONB.Representation.queryBinding allocates 3`() {
            Self.record("SQLite.JSONB.Representation.queryBinding", expected: 3) { Benchmark.consume(Self.sqlite8.queryBinding) }
        }

        @Test
        func `SQLite.JSONB.Representation.queryFragment allocates 5`() {
            Self.record("SQLite.JSONB.Representation.queryFragment", expected: 5) { Benchmark.consume(Self.sqlite8.queryFragment) }
        }

        @Test
        func `SQLite.Modifier.seconds(_:) allocates 3`() {
            Self.record("SQLite.Modifier.seconds(_:)", expected: 3) { Benchmark.consume(SQLite.Modifier.seconds(Self.sqlite9)) }
        }

        @Test
        func `SQLite.Modifier.start(of:) allocates 3`() {
            Self.record("SQLite.Modifier.start(of:)", expected: 3) { Benchmark.consume(SQLite.Modifier.start(of: Self.sqlite10)) }
        }

        @Test
        func `SQLite.Pragma.Database.List.tableFragment allocates 1`() {
            Self.record("SQLite.Pragma.Database.List.tableFragment", expected: 1) { Benchmark.consume(SQLite.Pragma.Database.List.tableFragment) }
        }

        @Test
        func `SQLite.Pragma.Foreign.Key.Check.tableFragment allocates 1`() {
            Self.record("SQLite.Pragma.Foreign.Key.Check.tableFragment", expected: 1) { Benchmark.consume(SQLite.Pragma.Foreign.Key.Check.tableFragment) }
        }
    }
#endif
