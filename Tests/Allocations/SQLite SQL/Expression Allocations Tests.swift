#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import ISO_9075_2
    import SQL
    import SQL_Macros
    import SQLite_SQL
    import Testing
    import Time

    private enum Color: String, SQLite.Affinity.`Protocol` {
        case red
    }

    extension SQLite.Modifier {
        fileprivate static var tomorrow: Self { .days(1) }
    }

    extension Allocations {
        @Test
        func `a value is cast`() {
            let digits = Self.column(String.self)
            let absent = Self.column(String?.self)
            Self.record(
                "SQL.Query.Expression.cast(as: Other.Type) where Other: SQLite.Affinity.`Protocol`, QueryValue: SQL.Query.Bindable",
                expected: 0
            ) { Benchmark.consume(digits.cast(as: Int.self)) }
            Self.record(
                "SQL.Query.Expression.cast(as: Other.Type) where Other._Optionalized: SQLite.Affinity.`Protocol`, Other: _OptionalPromotable & SQLite.Affinity.`Protocol`, QueryValue: SQL.Query.Bindable & _OptionalProtocol",
                expected: 0
            ) { Benchmark.consume(absent.cast(as: Int.self)) }
            Self.record("RawRepresentable.affinity", expected: 0) { Benchmark.consume(Color.affinity) }
        }

        @Test
        func `a condition states its likelihood`() {
            let condition = Self.column(Bool.self)
            Self.record("SQL.Query.Expression.likelihood(_:)", expected: 5) { Benchmark.consume(condition.likelihood(0.5)) }
            Self.record("SQL.Query.Expression.likely()", expected: 2) { Benchmark.consume(condition.likely()) }
            Self.record("SQL.Query.Expression.unlikely()", expected: 2) { Benchmark.consume(condition.unlikely()) }
        }

        @Test
        func `a text is searched and rewritten`() {
            let text = Self.column(String.self)
            let bytes = Self.column([Byte].self)
            Self.record("SQL.Query.Expression.glob(_:)", expected: 2) { Benchmark.consume(text.glob("a*")) }
            Self.record("SQL.Query.Expression.instr(_:)", expected: 3) { Benchmark.consume(text.instr(text)) }
            Self.record("SQL.Query.Expression.hex()", expected: 2) { Benchmark.consume(bytes.hex()) }
            Self.record("SQL.Query.Expression.quote()", expected: 2) { Benchmark.consume(text.quote()) }
            Self.record("SQL.Query.Expression.unicode()", expected: 2) { Benchmark.consume(text.unicode()) }
            Self.record("SQL.Query.Expression.unhex(_:)", expected: 3) { Benchmark.consume(text.unhex(text)) }
        }

        @Test
        func `a null takes another value`() {
            let absent = Self.column(Int?.self)
            let other = Self.column(Int.self)
            Self.record("SQL.Query.Expression.ifnull(_: some SQL.Query.Expression<W>)", expected: 3) { Benchmark.consume(absent.ifnull(other)) }
            Self.record("SQL.Query.Expression.ifnull(_: some SQL.Query.Expression<QueryValue>)", expected: 3) {
                Benchmark.consume(absent.ifnull(absent))
            }
        }

        @Test
        func `a date gives its parts`() {
            let instant = Self.column(Time.Instant.self)
            let modified = instant(.days(1))
            let modifier = SQLite.Modifier.days(1)
            Self.record("SQL.Query.Expression.strftime(_:)", expected: 5) { Benchmark.consume(instant.strftime("%d")) }
            Self.record("SQL.Query.Expression.year", expected: 7) { Benchmark.consume(instant.year) }
            Self.record("SQL.Query.Expression.month", expected: 7) { Benchmark.consume(instant.month) }
            Self.record("SQL.Query.Expression.day", expected: 7) { Benchmark.consume(instant.day) }
            Self.record("SQL.Query.Expression.hour", expected: 7) { Benchmark.consume(instant.hour) }
            Self.record("SQL.Query.Expression.minute", expected: 7) { Benchmark.consume(instant.minute) }
            Self.record("SQL.Query.Expression.second", expected: 7) { Benchmark.consume(instant.second) }
            Self.record("SQL.Query.Expression.fractionalSecond", expected: 7) { Benchmark.consume(instant.fractionalSecond) }
            Self.record("SQL.Query.Expression.weekday", expected: 7) { Benchmark.consume(instant.weekday) }
            Self.record("SQL.Query.Expression.day(of:)", expected: 7) { Benchmark.consume(instant.day(of: .month)) }
            Self.record("_DateTimeModifiable.callAsFunction(_:)", expected: 1) { Benchmark.consume(instant(modifier)) }
            Self.record("_ModifiedDate.fragment", expected: 11) { Benchmark.consume(modified.fragment) }
            Self.record("SQLite.Modifier.subscript(dynamicMember:)", expected: 4) { Benchmark.consume(modifier.tomorrow) }
        }

        @Test
        func `values of many rows are joined or added up`() {
            let text = Self.column(String.self)
            let number = Self.column(Int.self)
            Self.record("SQL.Query.Expression.joined(separator:filter:)", expected: 2) { Benchmark.consume(text.joined(separator: text)) }
            Self.record("SQL.Query.Expression.joined(separator:order:filter:)", expected: 2) {
                Benchmark.consume(text.joined(separator: text, order: text))
            }
            Self.record("SQL.Query.Expression.joined(duplicates:filter:)", expected: 2) { Benchmark.consume(text.joined(duplicates: .removed)) }
            Self.record("SQL.Query.Expression.joined(duplicates:order:filter:)", expected: 2) {
                Benchmark.consume(text.joined(duplicates: .removed, order: text))
            }
            Self.record("SQL.Query.Expression.total(duplicates:filter:)", expected: 2) { Benchmark.consume(number.total()) }
            Self.record("SQL.Query.Expression.sign()", expected: 2) { Benchmark.consume(number.sign()) }
        }
    }
#endif
