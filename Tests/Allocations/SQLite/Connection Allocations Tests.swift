#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import ISO_9075_2
    import ISO_9075_3
    import Order
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_Handle_Error
    import SQLite_SQL
    import Testing

    private struct Words: SQLite.Tokenizer.`Protocol` {
        static let name = "words"

        init(arguments: [String]) {}

        func tokens(in text: String, for reason: SQLite.Tokenizer.Reason, base: [SQLite.Tokenizer.Token]) -> [SQLite.Tokenizer.Token] { [] }
    }

    private struct One: SQLite.Function.Scalar {
        typealias Input = ()
        typealias Output = Int

        var name: String { "one" }
        var argumentCount: Int? { 0 }
        var isDeterministic: Bool { true }

        func invoke(_ decoder: inout some SQL.Query.Decoder) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value { .int(1) }
    }

    private struct Sum: SQLite.Function.Aggregate {
        typealias Input = Int
        typealias Output = Int

        var name: String { "summed" }
        var argumentCount: Int? { 1 }
        var isDeterministic: Bool { true }

        func step(_ decoder: inout some SQL.Query.Decoder) throws(ISO.`9075`.`2`.Value.Failure) -> Int { 1 }

        func invoke(_ arguments: some Swift.Sequence<Int>) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value { .int(1) }
    }

    extension Allocations {
        @Test(.timeLimit(.minutes(1)))
        func `a connection runs statements`() async throws {
            let database = try await Self.words()
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                Self.counting("SQLite.Connection.dialect", expected: 0) { Benchmark.consume(connection.dialect) }
                Self.counting("SQLite.Connection.isInsideTransaction", expected: 0) { Benchmark.consume(connection.isInsideTransaction) }
                Self.counting("SQLite.Connection.execute(_:)", expected: 2) { Benchmark.consume(try connection.execute("SELECT 1")) }
                Self.counting("SQLite.Connection.execute(script:)", expected: 0) { try connection.execute(script: "SELECT 1") }
                Self.counting("SQLite.Connection.fetchAll(_:decode:)", expected: 3) {
                    Benchmark.consume(try connection.fetchAll("SELECT 1") { row throws(ISO.`9075`.`3`.Error) in try row.value(at: 0) })
                }
                Self.counting("SQLite.Connection.fetchOne(_:decode:)", expected: 2) {
                    Benchmark.consume(try connection.fetchOne("SELECT 1") { row throws(ISO.`9075`.`3`.Error) in try row.value(at: 0) })
                }
                Self.counting("SQLite.Connection.fetchEach(_:decode:body:)", expected: 2) {
                    try connection.fetchEach("SELECT 1") { row throws(ISO.`9075`.`3`.Error) in
                        try row.value(at: 0)
                    } body: { _ in
                        .proceed
                    }
                }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `a connection writes`() async throws {
            let database = try await Self.words()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                Self.counting("SQLite.Connection.savepoint(_:)", expected: 0) { try connection.savepoint { .commit } }
                Self.counting("SQLite.Connection.seed(_:)", expected: 46) { try connection.seed { Word.Draft(text: "b") } }
            }
            try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.`3`.Error) in
                Self.counting("SQLite.Connection.transaction(_:)", expected: 0) { try connection.transaction { .commit } }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `a connection takes and drops extensions`() async throws {
            let database = try await Self.words()
            let collation = SQLite.Canonical()
            let bytes: [UInt8] = [97]
            Self.counting("SQLite.Canonical.compare(_:_:)", expected: 0) { Benchmark.consume(collation.compare(bytes.span.bytes, bytes.span.bytes)) }
            Self.counting("SQLite.Tokenizer.`Protocol`.base", expected: 0) { Benchmark.consume(Words(arguments: []).base) }
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                Self.counting("SQLite.Connection.add(collation:)", expected: 2) { connection.add(collation: collation) }
                Self.counting("SQLite.Connection.remove(collation:)", expected: 1) { connection.remove(collation: collation) }
                Self.counting("SQLite.Connection.add(tokenizer:)", expected: 4) { try connection.add(tokenizer: Words.self) }
                Self.counting("SQLite.Connection.add(function: some SQLite_SQL::SQLite.Function.Scalar)", expected: 3) { connection.add(function: One()) }
                Self.counting("SQLite.Connection.add(function: some SQLite_SQL::SQLite.Function.Aggregate)", expected: 3) { connection.add(function: Sum()) }
                Self.counting("SQLite.Connection.add(function: some SQLite_SQL::SQLite.Function.Window)", expected: 3) { connection.add(function: Sum().windowed) }
                Self.counting("SQLite.Connection.remove(function:)", expected: 1) { connection.remove(function: One()) }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `a row is read`() async throws {
            let database = try await Self.words()
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.fetchOne("SELECT 1, x'01', 'a'") { row throws(ISO.`9075`.`3`.Error) in
                    Self.counting("SQLite.Connection.Row.value(at:)", expected: 0) { Benchmark.consume(try row.value(at: 0)) }
                    Self.counting("SQLite.Connection.Row.bytes(at:)", expected: 0) { Benchmark.consume(try row.bytes(at: 1) == nil) }
                    Self.counting("SQLite.Connection.Row.text(at:)", expected: 0) { Benchmark.consume(try row.text(at: 2) == nil) }
                }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `rows are found and grouped`() async throws {
            let database = try await Self.words()
            let words = Word.all
            let identifiers = Word.select(\.id)
            let joined = Word.all.join(Place.all) { $0.id.eq($1.id) }.select { word, _ in word.id }
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                Self.counting("SQL::SQL.Keyed.Table.find(_:key:)", expected: 100) { Benchmark.consume(try Word.find(connection, key: 1)) }
                Self.counting("SQL.Query.Select.find(_:key:)", expected: 100) { Benchmark.consume(try words.find(connection, key: 1)) }
                Self.counting("SQL.Query.Select.sections(_: SQLite.Connection, by: (From.Definition) -> SQL.Sectioning<Key>)", expected: 57) {
                    Benchmark.consume(try words.sections(connection, by: { $0.text }))
                }
                Self.counting("SQL.Query.Select.sections(_: SQLite.Connection, by: KeyPath<From.Definition, some SQL.Query.Expression<Key>>)", expected: 57) {
                    Benchmark.consume(try words.sections(connection, by: \.text))
                }
                Self.counting("SQL.Select.sections(_: SQLite.Connection, by: (From.Definition, Joins.Definition) -> SQL.Sectioning<Key>)", expected: 60) {
                    Benchmark.consume(try joined.sections(connection, by: { word, _ in word.text }))
                }
                Self.counting("SQL.Select.sections(_: SQLite.Connection, by: KeyPath<From.Definition, some SQL.Query.Expression<Key>>)", expected: 49) {
                    Benchmark.consume(try identifiers.sections(connection, by: \.text))
                }
            }
        }
    }
#endif
