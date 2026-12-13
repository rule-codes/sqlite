#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import Cardinal
    import IETF_RFC_4122
    import ISO_9075
    import ISO_9075_Call_Level_Interface
    import ISO_9075_Information_Schema
    import Order
    import Path
    import SQL
    import SQLite
    import SQLite_SQL
    import SQLite_Shims
    import Testing
    import Time

    extension Allocations {
        static let sqlite2: SQLite.Configuration = SQLite.Configuration()

        @Test
        func `SQLite.Configuration.prepare(_:) allocates 2`() {
            var copy = Self.sqlite2
            Self.record("SQLite.Configuration.prepare(_:)", expected: 2) { Benchmark.consume(copy.prepare({ _ in })) }
        }

        @Test
        func `SQLite.Database.init(configuration:) allocates 83`() {
            Self.record("SQLite.Database.init(configuration:)", expected: 83) { Benchmark.consume(Result { () throws(SQLite.Error) in try SQLite.Database() }) }
        }
    }
#endif
