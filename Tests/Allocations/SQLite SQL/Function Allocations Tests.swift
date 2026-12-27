#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import ISO_9075_2
    import SQL
    import SQL_Macros
    import SQLite_SQL
    import Testing

    private struct Sum: SQLite.Function.Aggregate {
        typealias Input = Int
        typealias Output = Int

        var name: String { "sum" }
        var argumentCount: Int? { 1 }
        var isDeterministic: Bool { true }

        func step(_ decoder: inout some SQL.Query.Decoder) throws(ISO.`9075`.`2`.Value.Failure) -> Int { 1 }

        func invoke(_ arguments: some Swift.Sequence<Int>) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
            .int(Int64(arguments.reduce(0, +)))
        }
    }

    extension Allocations {
        @Test
        func `an aggregate runs as a window`() {
            let sum = Sum()
            let windowed = Sum().windowed
            let state: ArraySlice<Int> = [1, 2]
            Self.record("SQLite.Function.Windowed.init(_:)", expected: 0) { Benchmark.consume(SQLite.Function.Windowed(sum)) }
            Self.record("SQLite.Function.Windowed.name", expected: 0) { Benchmark.consume(windowed.name) }
            Self.record("SQLite.Function.Windowed.argumentCount", expected: 0) { Benchmark.consume(windowed.argumentCount) }
            Self.record("SQLite.Function.Windowed.isDeterministic", expected: 0) { Benchmark.consume(windowed.isDeterministic) }
            Self.record("SQLite.Function.Windowed.initial", expected: 0) { Benchmark.consume(windowed.initial) }
            Self.record("SQLite.Function.Aggregate.windowed", expected: 0) { Benchmark.consume(sum.windowed) }
            Self.record("_DatabaseFunctionDeallocated.description", expected: 0) { Benchmark.consume(_DatabaseFunctionDeallocated("a").description) }
            Self.record("SQLite.Function.Windowed.value(of:)", expected: 2) {
                Benchmark.consume(Result { () throws(ISO.`9075`.`2`.Value.Failure) in try windowed.value(of: state) })
            }
            Self.record("SQLite.Function.Window.invoke(_:)", expected: 8) {
                Benchmark.consume(Result { () throws(ISO.`9075`.`2`.Value.Failure) in try windowed.invoke(state) })
            }
            Self.record("SQLite.Function.Windowed.step(_:)", expected: 0) {
                var cell = Cell()
                Benchmark.consume(Result { () throws(ISO.`9075`.`2`.Value.Failure) in try windowed.step(&cell) })
            }
            Self.record("SQLite.Function.Windowed.add(_:to:)", expected: 1) {
                var grown = state
                windowed.add(3, to: &grown)
                Benchmark.consume(grown)
            }
            Self.record("SQLite.Function.Windowed.remove(_:from:)", expected: 0) {
                var shrunk = state
                do { try windowed.remove(1, from: &shrunk) } catch {}
                Benchmark.consume(shrunk)
            }
        }
    }
#endif
