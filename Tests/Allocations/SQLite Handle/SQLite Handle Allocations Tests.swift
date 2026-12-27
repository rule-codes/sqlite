#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Cardinal
    import Ordinal
    import SQLite_Handle
    import SQLite_Handle_Error
    import Testing

    extension Allocations {
        static func handle() throws(SQLite.Error) -> SQLite.Handle {
            let handle = try SQLite.Handle(filename: .memory)
            var statement = try Self.statement("CREATE TABLE t(a TEXT)", on: handle)
            _ = try statement.step()
            return handle
        }

        static func statement(_ sql: Swift.String, on handle: borrowing SQLite.Handle) throws(SQLite.Error) -> SQLite.Statement {
            var text = Substring(sql)
            guard let statement = try handle.prepare(&text) else { throw SQLite.Error(extendedCode: .error) }
            return statement
        }

        static func counting(_ call: Swift.String, expected: Swift.UInt, _ body: () throws(SQLite.Error) -> Swift.Void) throws(SQLite.Error) {
            var failure: SQLite.Error?
            Self.record(call, expected: expected) {
                do throws(SQLite.Error) { try body() } catch { failure = error }
            }
            if let failure { throw failure }
        }

        static func reading(
            _ call: Swift.String,
            expected: Swift.UInt,
            _ statement: inout SQLite.Statement,
            _ body: (borrowing SQLite.Statement.Row) throws(SQLite.Error) -> Swift.Void
        ) throws(SQLite.Error) {
            statement.reset()
            guard let row = try statement.step() else { throw SQLite.Error(extendedCode: .error) }
            try Self.counting(call, expected: expected) { () throws(SQLite.Error) in try body(row) }
        }

        @Test
        func `a connection is opened, asked and closed`() throws {
            try Self.counting("SQLite.Handle.init(filename:options:)", expected: 108) { () throws(SQLite.Error) in Benchmark.consume(try SQLite.Handle(filename: .memory)) }
            try Self.counting("SQLite.Handle.close()", expected: 108) { () throws(SQLite.Error) in try SQLite.Handle(filename: .memory).close() }
            try Self.counting("SQLite.Handle.close(_:)", expected: 108) { () throws(SQLite.Error) in
                var handle: SQLite.Handle? = try SQLite.Handle(filename: .memory)
                try SQLite.Handle.close(&handle)
            }
        }

        @Test
        func `a statement is prepared`() throws {
            let handle = try Self.handle()
            try Self.counting("SQLite.Handle.prepare(_:options:)", expected: 0) { () throws(SQLite.Error) in
                var sql: Substring = "SELECT 1"
                Benchmark.consume(try handle.prepare(&sql))
            }
            let characters = "SELECT 1".utf8CString
            try Self.counting("SQLite.Handle.prepare(cString:options:)", expected: 0) { () throws(SQLite.Error) in
                try characters.withUnsafeBufferPointer { buffer throws(SQLite.Error) in
                    guard var text = buffer.baseAddress else { return }
                    Benchmark.consume(unsafe try handle.prepare(cString: &text))
                }
            }
            try Self.counting("SQLite.Statement.finalize()", expected: 0) { () throws(SQLite.Error) in try Self.statement("SELECT 1", on: handle).finalize() }
            Self.record("SQLite.Error.init(connection:statement:)", expected: 0) { Benchmark.consume(unsafe SQLite.Error(connection: handle.pointer)) }
        }

        @Test
        func `a statement is asked`() throws {
            let handle = try Self.handle()
            let statement = try Self.statement("SELECT :a, a FROM t", on: handle)
            try Self.counting("SQLite.Statement.sql", expected: 1) { () throws(SQLite.Error) in Benchmark.consume(statement.sql) }
            try Self.counting("SQLite.Statement.isReadonly", expected: 0) { () throws(SQLite.Error) in Benchmark.consume(statement.isReadonly) }
            try Self.counting("SQLite.Statement.isBusy", expected: 0) { () throws(SQLite.Error) in Benchmark.consume(statement.isBusy) }
            try Self.counting("SQLite.Statement.parameters", expected: 0) { () throws(SQLite.Error) in Benchmark.consume(statement.parameters.count) }
            try Self.counting("SQLite.Statement.Parameters.count", expected: 0) { () throws(SQLite.Error) in Benchmark.consume(statement.parameters.count) }
            try Self.counting("SQLite.Statement.Parameters.name(at:)", expected: 0) { () throws(SQLite.Error) in Benchmark.consume(statement.parameters.name(at: 1)) }
            try Self.counting("SQLite.Statement.Parameters.index(named:)", expected: 1) { () throws(SQLite.Error) in Benchmark.consume(statement.parameters.index(named: ":a")) }
            try Self.counting("SQLite.Statement.columns", expected: 0) { () throws(SQLite.Error) in Benchmark.consume(statement.columns.count) }
            try Self.counting("SQLite.Statement.Columns.count", expected: 0) { () throws(SQLite.Error) in Benchmark.consume(statement.columns.count) }
            try Self.counting("SQLite.Statement.Columns.name(at:)", expected: 0) { () throws(SQLite.Error) in Benchmark.consume(try statement.columns.name(at: 1)) }
            try Self.counting("SQLite.Statement.Columns.declaration(at:)", expected: 0) { () throws(SQLite.Error) in Benchmark.consume(try statement.columns.declaration(at: 1)) }
        }

        @Test
        func `a value is bound`() throws {
            let handle = try Self.handle()
            let bytes: [UInt8] = [1, 2]
            var statement = try Self.statement("SELECT ?", on: handle)
            try Self.counting("SQLite.Statement.bind(null:)", expected: 0) { () throws(SQLite.Error) in try statement.bind(null: 1) }
            try Self.counting("SQLite.Statement.bind(integer:at:)", expected: 0) { () throws(SQLite.Error) in try statement.bind(integer: 1, at: 1) }
            try Self.counting("SQLite.Statement.bind(real:at:)", expected: 0) { () throws(SQLite.Error) in try statement.bind(real: 1.5, at: 1) }
            try Self.counting("SQLite.Statement.bind(text:at:)", expected: 0) { () throws(SQLite.Error) in try statement.bind(text: "a", at: 1) }
            try Self.counting("SQLite.Statement.bind(blob:at:)", expected: 0) { () throws(SQLite.Error) in try statement.bind(blob: bytes.span.bytes, at: 1) }
            try Self.counting("SQLite.Statement.bind(zeroes:at:)", expected: 0) { () throws(SQLite.Error) in try statement.bind(zeroes: 2, at: 1) }
            try Self.counting("SQLite.Statement.unbind()", expected: 0) { () throws(SQLite.Error) in statement.unbind() }
        }

        @Test
        func `a row is read`() throws {
            let handle = try Self.handle()
            var statement = try Self.statement("SELECT 1, 1.5, 'a', x'01'", on: handle)
            try Self.counting("SQLite.Statement.step()", expected: 0) { () throws(SQLite.Error) in
                statement.reset()
                Benchmark.consume(try statement.step() == nil)
            }
            try Self.counting("SQLite.Statement.reset()", expected: 0) { () throws(SQLite.Error) in Benchmark.consume(statement.reset()) }
            try Self.reading("SQLite.Statement.Row.count", expected: 0, &statement) { row throws(SQLite.Error) in Benchmark.consume(row.count) }
            try Self.reading("SQLite.Statement.Row.name(at:)", expected: 0, &statement) { row throws(SQLite.Error) in Benchmark.consume(try row.name(at: 0)) }
            try Self.reading("SQLite.Statement.Row.kind(at:)", expected: 0, &statement) { row throws(SQLite.Error) in Benchmark.consume(try row.kind(at: 0)) }
            try Self.reading("SQLite.Statement.Row.integer(at:)", expected: 0, &statement) { row throws(SQLite.Error) in Benchmark.consume(try row.integer(at: 0)) }
            try Self.reading("SQLite.Statement.Row.real(at:)", expected: 0, &statement) { row throws(SQLite.Error) in Benchmark.consume(try row.real(at: 1)) }
            try Self.reading("SQLite.Statement.Row.text(at:)", expected: 0, &statement) { row throws(SQLite.Error) in Benchmark.consume(try row.text(at: 2) == nil) }
            try Self.reading("SQLite.Statement.Row.blob(at:)", expected: 0, &statement) { row throws(SQLite.Error) in Benchmark.consume(try row.blob(at: 3) == nil) }
        }
    }
#endif
