#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_9562
    import ISO_9075_2
    import SQL
    import SQL_Macros
    import SQLite_SQL
    import Testing
    import Time

    extension Allocations {
        @Test
        func `a JSON table names its columns`() {
            typealias Text = SQLite.JSON.Each<Int, Int>
            typealias Binary = SQLite.JSONB.Each<Int, Int>
            let text = Text.columns
            let binary = Binary.columns
            Self.record("SQLite.JSON.Each.Columns.all", expected: 11) { Benchmark.consume(Text.Columns.all) }
            Self.record("SQLite.JSONB.Each.Columns.all", expected: 11) { Benchmark.consume(Binary.Columns.all) }
            Self.record("SQLite.JSON.Each.Columns.key", expected: 1) { Benchmark.consume(text.key) }
            Self.record("SQLite.JSON.Each.Columns.value", expected: 1) { Benchmark.consume(text.value) }
            Self.record("SQLite.JSON.Each.primary", expected: 1) { Benchmark.consume(Text.primary) }
            Self.record("SQLite.JSONB.Each.Columns.key", expected: 1) { Benchmark.consume(binary.key) }
            Self.record("SQLite.JSONB.Each.Columns.value", expected: 1) { Benchmark.consume(binary.value) }
            Self.record("SQLite.JSONB.Each.primary", expected: 1) { Benchmark.consume(Binary.primary) }
        }

        @Test
        func `a document is bound`() {
            let text = SQLite.JSON.Representation(output: 1)
            let binary = SQLite.JSONB.Representation(output: 1)
            let fragment: ISO.`9075`.`2`.Fragment = "value"
            // CEILING: JSON's Codable coder keeps a node and boxes its encoder and its single-value container; the fourth is the written bytes.
            Self.record("SQLite.JSON.Representation.parameter", expected: 4) { Benchmark.consume(text.parameter) }
            // CEILING: JSON's Codable coder keeps a node and boxes its encoder and its single-value container; the fourth is the written bytes.
            Self.record("SQLite.JSONB.Representation.parameter", expected: 4) { Benchmark.consume(binary.parameter) }
            // CEILING: The four of `parameter`, and two for the fragment around the value.
            Self.record("SQLite.JSONB.Representation.fragment", expected: 6) { Benchmark.consume(binary.fragment) }
            Self.record("SQLite.JSONB.Representation.fragment(decoding:)", expected: 2) {
                Benchmark.consume(SQLite.JSONB.Representation<Int>.fragment(decoding: fragment))
            }
        }

        @Test
        func `a UUID is bound`() {
            let bytes = SQLite.Identifier.Bytes(output: .dns)
            let text = SQLite.Identifier.Uppercased(output: .dns)
            Self.record("SQLite.Identifier.Bytes.parameter", expected: 2) { Benchmark.consume(bytes.parameter) }
            Self.record("SQLite.Identifier.Uppercased.parameter", expected: 1) { Benchmark.consume(text.parameter) }
        }

        @Test
        func `a modifier is written`() {
            let modifier = SQLite.Modifier.days(1)
            Self.record("SQLite.Modifier.days(_: some BinaryInteger)", expected: 3) { Benchmark.consume(modifier.days(1)) }
            Self.record("SQLite.Modifier.hours(_: some BinaryInteger)", expected: 3) { Benchmark.consume(modifier.hours(1)) }
            Self.record("SQLite.Modifier.milliseconds(_: some BinaryInteger)", expected: 3) { Benchmark.consume(modifier.milliseconds(1)) }
            Self.record("SQLite.Modifier.minutes(_: some BinaryInteger)", expected: 3) { Benchmark.consume(modifier.minutes(1)) }
            Self.record("SQLite.Modifier.months(_: some BinaryInteger)", expected: 3) { Benchmark.consume(modifier.months(1)) }
            Self.record("SQLite.Modifier.weekday(_: some BinaryInteger)", expected: 3) { Benchmark.consume(modifier.weekday(1)) }
            Self.record("SQLite.Modifier.years(_: some BinaryInteger)", expected: 3) { Benchmark.consume(modifier.years(1)) }
            Self.record("SQLite.Modifier.months(_: some BinaryInteger, _: Overflow)", expected: 4) { Benchmark.consume(modifier.months(1, .ceiling)) }
            Self.record("SQLite.Modifier.years(_: some BinaryInteger, _: Overflow)", expected: 4) { Benchmark.consume(modifier.years(1, .ceiling)) }
            Self.record("SQLite.Modifier.seconds(_: Double)", expected: 3) { Benchmark.consume(modifier.seconds(1.5)) }
            Self.record("SQLite.Modifier.start(of: Unit)", expected: 3) { Benchmark.consume(modifier.start(of: .day)) }
        }

        @Test
        func `a pragma is written`() {
            Self.record("SQLite.Pragma.Check.Integrity.get", expected: 1) { Benchmark.consume(SQLite.Pragma.Check.Integrity.get) }
            Self.record("SQLite.Pragma.Check.Quick.get", expected: 1) { Benchmark.consume(SQLite.Pragma.Check.Quick.get) }
            Self.record("SQLite.Pragma.Foreign.Key.Deferral.get", expected: 1) { Benchmark.consume(SQLite.Pragma.Foreign.Key.Deferral.get) }
            Self.record("SQLite.Pragma.Foreign.Key.Enforcement.get", expected: 1) { Benchmark.consume(SQLite.Pragma.Foreign.Key.Enforcement.get) }
            Self.record("SQLite.Pragma.Journal.Mode.get", expected: 1) { Benchmark.consume(SQLite.Pragma.Journal.Mode.get) }
            Self.record("SQLite.Pragma.Version.Data.get", expected: 1) { Benchmark.consume(SQLite.Pragma.Version.Data.get) }
            Self.record("SQLite.Pragma.Version.User.get", expected: 1) { Benchmark.consume(SQLite.Pragma.Version.User.get) }
            Self.record("SQLite.Pragma.Foreign.Key.Deferral.set(_:)", expected: 3) {
                Benchmark.consume(SQLite.Pragma.Foreign.Key.Deferral.set(.enabled))
            }
            Self.record("SQLite.Pragma.Foreign.Key.Enforcement.set(_:)", expected: 3) {
                Benchmark.consume(SQLite.Pragma.Foreign.Key.Enforcement.set(.enabled))
            }
            Self.record("SQLite.Pragma.Journal.Mode.set(_:)", expected: 3) { Benchmark.consume(SQLite.Pragma.Journal.Mode.set(.delete)) }
            Self.record("SQLite.Pragma.Version.User.set(_:)", expected: 3) { Benchmark.consume(SQLite.Pragma.Version.User.set(1)) }
            Self.record("SQLite.Pragma.Database.List.primary", expected: 1) { Benchmark.consume(SQLite.Pragma.Database.List.primary) }
            Self.record("SQLite.Pragma.Foreign.Key.Check.primary", expected: 1) { Benchmark.consume(SQLite.Pragma.Foreign.Key.Check.primary) }
        }

        @Test
        func `a statement about the database is written`() {
            let statement = SQLite.Changes.last
            let columns = Meta.columns
            let number = Self.column(Int.self)
            Self.record("SQLite.Changes.last", expected: 1) { Benchmark.consume(SQLite.Changes.last) }
            Self.record("SQLite.Changes.total", expected: 1) { Benchmark.consume(SQLite.Changes.total) }
            Self.record("SQLite.Schema.count", expected: 22) { Benchmark.consume(SQLite.Schema.count) }
            Self.record("SQL.Search.Engine.Indexing.sqlite", expected: 2) { Benchmark.consume(SQL.Search.Engine.Indexing.sqlite) }
            Self.record("SQL.Search.Engine.sqlite", expected: 2) { Benchmark.consume(SQL.Search.Engine.sqlite) }
            Self.record("SQLite.Plan.of(_:)", expected: 4) { Benchmark.consume(SQLite.Plan.of(statement)) }
            Self.record("SQLite.Schema.contains(_:named:)", expected: 62) { Benchmark.consume(SQLite.Schema.contains("table", named: "a")) }
            Self.record("SQL.Definition.rowid", expected: 3) { Benchmark.consume(columns.rowid) }
            Self.record("SQL.Query.Expression.randomblob()", expected: 2) { Benchmark.consume(number.randomblob()) }
            Self.record("SQL.Query.Expression.zeroblob()", expected: 2) { Benchmark.consume(number.zeroblob()) }
        }

        @Test
        func `the current moment is written`() {
            Self.record("SQL.Query.Expression.now where Self == _ModifiedDate<SQLite.Instant.Julian>", expected: 2) {
                Benchmark.consume(_ModifiedDate<SQLite.Instant.Julian>.now)
            }
            Self.record("SQL.Query.Expression.now where Self == _ModifiedDate<SQLite.Instant.Unix>", expected: 2) {
                Benchmark.consume(_ModifiedDate<SQLite.Instant.Unix>.now)
            }
            Self.record("SQL.Query.Expression.now where Self == _ModifiedDate<Time.Instant>", expected: 2) {
                Benchmark.consume(_ModifiedDate<Time.Instant>.now)
            }
        }
    }
#endif
