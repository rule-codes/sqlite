import SQLite_Handle
import SQLite_Handle_C_Library_Shims
import SQLite_Handle_Error
import Testing

#if canImport(Darwin)
    import Darwin
#elseif os(Windows)
    import ucrt
#else
    import Glibc
#endif

@Suite
struct `SQLite.Handle Tests` {

    @Test
    func `a file, an in-memory and a URI database open with the caller's options, and close`() throws {
        let folder = try folder()
        let path = "\(folder)/open.sqlite"
        defer { delete([path], in: folder) }
        do {
            let file = try SQLite.Handle(filename: .init(rawValue: path))
            try run(file, "CREATE TABLE t(x)")
            file.close()
        }
        let readOnly = try SQLite.Handle(filename: .init(rawValue: path), options: .readonly)
        #expect(throws: SQLite.Error.self) { try run(readOnly, "INSERT INTO t VALUES (1)") }
        let memory = try SQLite.Handle(filename: .memory)
        try run(memory, "CREATE TABLE t(x)")
        let uri = try SQLite.Handle(filename: .init(rawValue: "file:\(path)?mode=ro"), options: [.readwrite, .uri])
        #expect(throws: SQLite.Error.self) { try run(uri, "INSERT INTO t VALUES (1)") }
    }

    @Test
    func `the temporary filename opens a private database`() throws {
        let handle = try SQLite.Handle(filename: .temporary)
        let inside = handle.isInsideTransaction
        #expect(!inside)
        #expect(SQLite.Handle.Filename.memory.description == ":memory:")
    }

    @Test
    func `each option of opening does what SQLite says of it`() throws {
        let folder = try folder()
        let path = "\(folder)/options.sqlite"
        let link = "\(folder)/link.sqlite"
        defer { delete([path, link], in: folder) }

        let memory = try SQLite.Handle(filename: .init(rawValue: path), options: [.readwrite, .create, .memory])
        try run(memory, "CREATE TABLE t(x)")
        #expect(!exists(path))

        let file = try SQLite.Handle(filename: .init(rawValue: path))
        try run(file, "CREATE TABLE t(x)")
        #if !os(Windows)
            #expect(unsafe symlink(path, link) == 0)
            _ = try SQLite.Handle(filename: .init(rawValue: link), options: .readwrite)
            #expect(throws: SQLite.Error.self) { _ = try SQLite.Handle(filename: .init(rawValue: link), options: [.readwrite, .nofollow]) }
        #endif

        let name: SQLite.Handle.Filename = "file:sqlite-handle-options?mode=memory"
        let first = try SQLite.Handle(filename: name, options: [.readwrite, .create, .uri, .sharedcache])
        try run(first, "CREATE TABLE shared(x)")
        let second = try SQLite.Handle(filename: name, options: [.readwrite, .create, .uri, .sharedcache])
        #expect(try integers(second, "SELECT count(*) FROM shared") == [0])
        let apart = try SQLite.Handle(filename: name, options: [.readwrite, .create, .uri, .privatecache])
        #expect(throws: SQLite.Error.self) { _ = try integers(apart, "SELECT count(*) FROM shared") }

        let serialized = try SQLite.Handle(filename: .memory, options: [.readwrite, .create, .fullmutex])
        let unserialized = try SQLite.Handle(filename: .memory, options: [.readwrite, .create, .nomutex])
        #expect(unsafe sqlite3_db_mutex(serialized.pointer) != nil)
        #expect(unsafe sqlite3_db_mutex(unserialized.pointer) == nil)
    }

    @Test
    func `a database that cannot be opened is an error that names it`() {
        let path = "no such folder/x.sqlite"
        let error = #expect(throws: SQLite.Error.self) { _ = try SQLite.Handle(filename: .init(rawValue: path)) }
        #expect(error?.code == .cannotOpen)
        #expect(error?.message?.hasSuffix(path) == true)
    }

    @Test
    func `an error of a result code carries what SQLite says of the code, and the statement`() {
        let error = SQLite.Error(code: SQLITE_CONSTRAINT, statement: "INSERT INTO t VALUES (1)")
        #expect(error.code == .constraint)
        #expect(error.message == "constraint failed")
        #expect(error.statement == "INSERT INTO t VALUES (1)")
    }

    @Test
    func `the C handle takes calls this package does not make`() throws {
        let handle = try SQLite.Handle(filename: .memory)
        #expect(unsafe sqlite3_exec(handle.pointer, "PRAGMA user_version = 7", nil, nil, nil) == SQLITE_OK)
        #expect(try integers(handle, "PRAGMA user_version") == [7])
    }

    @Test
    func `the statements of a script are taken one by one, with the persistent option`() throws {
        let handle = try SQLite.Handle(filename: .memory)
        var rest: Substring = "CREATE TABLE t(x); ; -- note\nINSERT INTO t VALUES ('é;');\n SELECT x FROM t; -- end"
        var statements: [String] = []
        while !rest.isEmpty {
            guard var statement = try handle.prepare(&rest, options: .persistent) else { continue }
            statements.append(statement.sql)
            while try statement.step() != nil {}
        }
        #expect(statements.count == 3)
        #expect(statements.first == "CREATE TABLE t(x);")
        #expect(statements.last?.hasSuffix("SELECT x FROM t;") == true)
        var zero: Substring = "SELECT 1;\0SELECT 2"
        _ = try handle.prepare(&zero)
        _ = try handle.prepare(&zero)
        #expect(zero.isEmpty)
    }

    @Test
    func `a statement steps, resets, unbinds and finalizes`() throws {
        let handle = try SQLite.Handle(filename: .memory)
        var statement = try prepare(handle, "SELECT ?1")
        try statement.bind(integer: 5, at: 1)
        #expect(try first(&statement) == 5)
        let busy = statement.isBusy
        statement.reset()
        let idle = !statement.isBusy
        #expect(busy && idle)
        #expect(try first(&statement) == 5)
        statement.reset()
        statement.unbind()
        #expect(try kind(&statement) == .null)
        try statement.finalize()
    }

    @Test
    func `finalizing reports the error of the last step`() throws {
        let handle = try SQLite.Handle(filename: .memory)
        try run(handle, "CREATE TABLE t(x UNIQUE); INSERT INTO t VALUES (1)")
        var statement = try prepare(handle, "INSERT INTO t VALUES (1)")
        #expect(throws: SQLite.Error.self) { _ = try statement.step() != nil }
        do throws(SQLite.Error) {
            try statement.finalize()
            Issue.record("the failed step was not reported")
        } catch {
            #expect(error.code == .constraint)
        }
    }

    @Test
    func `every type of value binds by index, and parameters have a count and names`() throws {
        let handle = try SQLite.Handle(filename: .memory)
        var statement = try prepare(handle, "SELECT :integer, :real, :text, :blob, :empty, :zeroes, :null")
        let count = statement.parameters.count
        let name = statement.parameters.name(at: 3)
        let question = try prepare(handle, "SELECT ?")
        let unnamed = question.parameters.name(at: 1)
        #expect(unnamed == nil)
        let indices = [statement.parameters.index(named: ":blob"), statement.parameters.index(named: ":none")]
        #expect(count == 7)
        #expect(name == ":text")
        #expect(indices == [4, nil])
        try statement.bind(integer: .min, at: 1)
        try statement.bind(real: 0.5, at: 2)
        try statement.bind(text: "naïve\0end", at: 3)
        let bytes: [UInt8] = [1, 0, 2]
        try statement.bind(blob: bytes.span.bytes, at: 4)
        try statement.bind(blob: RawSpan(), at: 5)
        try statement.bind(zeroes: 4, at: 6)
        try statement.bind(null: 7)
        do {
            guard let row = try statement.step() else {
                Issue.record("no row")
                return
            }
            #expect(try row.integer(at: 0) == .min)
            #expect(try row.real(at: 1) == 0.5)
            #expect(try row.blob(at: 2)?.byteCount == 10)
            #expect(try row.blob(at: 3)?.byteCount == 3)
            #expect(try row.kind(at: 4) == .blob)
            #expect(try row.blob(at: 4)?.byteCount == 0)
            #expect(try row.blob(at: 5)?.byteCount == 4)
            #expect(try row.kind(at: 6) == .null)
        }
        for index in [0, 8, Ordinal(UInt.max)] as [Ordinal] {
            #expect(throws: SQLite.Error.self) { try statement.bind(null: index) }
            #expect(throws: SQLite.Error.self) { try statement.bind(integer: 1, at: index) }
            #expect(throws: SQLite.Error.self) { try statement.bind(real: 1, at: index) }
            #expect(throws: SQLite.Error.self) { try statement.bind(text: "a", at: index) }
            #expect(throws: SQLite.Error.self) { try statement.bind(blob: bytes.span.bytes, at: index) }
            #expect(throws: SQLite.Error.self) { try statement.bind(blob: RawSpan(), at: index) }
            #expect(throws: SQLite.Error.self) { try statement.bind(zeroes: 1, at: index) }
        }
    }

    @Test
    func `an option of preparing that has no name here still reaches SQLite`() throws {
        let handle = try SQLite.Handle(filename: .memory)
        try run(handle, "CREATE VIRTUAL TABLE words USING fts5(word)")
        var rest: Substring = "SELECT word FROM words"
        let error = #expect(throws: SQLite.Error.self) { _ = try handle.prepare(&rest, options: .init(rawValue: UInt32(SQLITE_PREPARE_NO_VTAB))) }
        #expect(error?.message?.contains("words") == true)
    }

    @Test
    func `columns have a count, names, declared types and values that are lent, not copied`() throws {
        let handle = try SQLite.Handle(filename: .memory)
        try run(handle, "CREATE TABLE t(a INTEGER, b TEXT); INSERT INTO t VALUES (1, 'word')")
        var statement = try prepare(handle, "SELECT a, b, a + 1 AS c, NULL FROM t")
        let count = statement.columns.count
        let name = try statement.columns.name(at: 2)
        let types = [try statement.columns.declaration(at: 1), try statement.columns.declaration(at: 2)]
        #expect(count == 4)
        #expect(name == "c")
        #expect(types == ["TEXT", nil])
        guard let row = try statement.step() else {
            Issue.record("no row")
            return
        }
        #expect(row.count == 4)
        #expect(try row.name(at: 0) == "a")
        #expect(try row.kind(at: 0) == .integer)
        #expect(try row.kind(at: 1) == .text)
        guard let text = try row.text(at: 1) else {
            Issue.record("no text")
            return
        }
        #expect(text.span.count == 4)
        if case .some = try row.text(at: 3) { Issue.record("NULL has no text") }
        if case .some = try row.blob(at: 3) { Issue.record("NULL has no bytes") }
    }

    @Test(arguments: [2, Ordinal(UInt(Int32.max)), Ordinal(UInt(Int32.max) + 1), Ordinal(UInt.max)])
    func `a column past the last one is an error, for its value and for its name`(index: Ordinal) throws {
        let handle = try SQLite.Handle(filename: .memory)
        var statement = try prepare(handle, "SELECT 1, 'word'")
        #expect(throws: SQLite.Error(extendedCode: .range, message: "no column \(index)")) { _ = try statement.columns.name(at: index) }
        #expect(throws: SQLite.Error(extendedCode: .range, message: "no column \(index)")) { _ = try statement.columns.declaration(at: index) }
        guard let row = try statement.step() else {
            Issue.record("no row")
            return
        }
        #expect(throws: SQLite.Error(extendedCode: .range, message: "no column \(index)")) { _ = try row.name(at: index) }
        #expect(throws: SQLite.Error(extendedCode: .range, message: "no column \(index)")) { _ = try row.kind(at: index) }
        #expect(throws: SQLite.Error(extendedCode: .range, message: "no column \(index)")) { _ = try row.integer(at: index) }
        #expect(throws: SQLite.Error(extendedCode: .range, message: "no column \(index)")) { _ = try row.real(at: index) }
        #expect(throws: SQLite.Error(extendedCode: .range, message: "no column \(index)")) { _ = try row.text(at: index) != nil }
        #expect(throws: SQLite.Error(extendedCode: .range, message: "no column \(index)")) { _ = try row.blob(at: index) != nil }
    }

    @Test
    func `a statement longer than SQLite can count is an error`() throws {
        #expect(try SQLite.Handle.length(of: Int(Int32.max)) == .max)
        let error = #expect(throws: SQLite.Error.self) { _ = try SQLite.Handle.length(of: Int(Int32.max) + 1) }
        #expect(error?.code == .tooBig)
    }

    @Test
    func `a statement longer than the connection allows is an error, and stays where it was`() throws {
        let handle = try SQLite.Handle(filename: .memory)
        _ = unsafe sqlite3_limit(handle.pointer, SQLITE_LIMIT_SQL_LENGTH, 10)
        var rest: Substring = "SELECT 'a long word'"
        let error = #expect(throws: SQLite.Error.self) { _ = try handle.prepare(&rest) }
        #expect(error?.code == .tooBig)
        #expect(rest == "SELECT 'a long word'")
    }

    @Test
    func `a text that is not UTF-8 is an error`() throws {
        let handle = try SQLite.Handle(filename: .memory)
        var statement = try prepare(handle, "SELECT CAST(x'FF' AS TEXT)")
        guard let row = try statement.step() else {
            Issue.record("no row")
            return
        }
        #expect(throws: SQLite.Error.self) { _ = try row.text(at: 0) != nil }
    }

    #if os(Linux)
        @Test
        func `a value that finds no memory to become text is an error`() async {
            await #expect(processExitsWith: .success) {
                let handle = try SQLite.Handle(filename: .memory)
                try run(handle, "PRAGMA encoding = 'UTF-16le'")
                var statement = try prepare(handle, "SELECT printf('%.*c', 20000000, 'x')")
                guard let row = try statement.step() else {
                    Issue.record("no row")
                    return
                }
                var before = rlimit()
                #expect(unsafe getrlimit(__rlimit_resource_t(RLIMIT_AS.rawValue), &before) == 0)
                var least = rlimit(rlim_cur: 1, rlim_max: before.rlim_max)
                #expect(unsafe setrlimit(__rlimit_resource_t(RLIMIT_AS.rawValue), &least) == 0)
                var refused: SQLite.Error?
                do throws(SQLite.Error) { _ = try row.text(at: 0) != nil } catch { refused = error }
                #expect(unsafe setrlimit(__rlimit_resource_t(RLIMIT_AS.rawValue), &before) == 0)
                #expect(refused?.code == .noMemory)
            }
        }
    #endif

    @Test
    func `a statement says whether it only reads and gives its C handle`() throws {
        let handle = try SQLite.Handle(filename: .memory)
        try run(handle, "CREATE TABLE t(x)")
        let read = try prepare(handle, "SELECT x FROM t")
        let write = try prepare(handle, "DELETE FROM t")
        let reads = [read.isReadonly, write.isReadonly]
        let columns = unsafe sqlite3_column_count(read.pointer)
        #expect(reads == [true, false])
        #expect(columns == 1)
    }

    @Test
    func `a connection counts changes, knows the last row id and can be interrupted`() throws {
        let handle = try SQLite.Handle(filename: .memory)
        try run(handle, "CREATE TABLE t(x); INSERT INTO t VALUES (1), (2); INSERT INTO t VALUES (3)")
        #expect(handle.changes == 1)
        #expect(handle.totalChanges == 3)
        #expect(handle.lastInsertedRowID == 3)
        var statement = try prepare(handle, "SELECT x FROM t")
        #expect(try first(&statement) == 1)
        handle.interrupt()
        let error = #expect(throws: SQLite.Error.self) { while try statement.step() != nil {} }
        #expect(error?.code == .interrupt)
    }

    @Test
    func `an error has the extended code, the message and the statement`() throws {
        let handle = try SQLite.Handle(filename: .memory)
        try run(handle, "CREATE TABLE t(x UNIQUE); INSERT INTO t VALUES (1)")
        var statement = try prepare(handle, "INSERT INTO t VALUES (1)")
        let error = #expect(throws: SQLite.Error.self) { _ = try statement.step() != nil }
        #expect(error?.extendedCode == .constraint(.unique))
        #expect(error?.code == .constraint)
        #expect(error?.message == "UNIQUE constraint failed: t.x")
        #expect(error?.statement == "INSERT INTO t VALUES (1)")
        var rest: Substring = "SELEKT 1"
        let syntax = #expect(throws: SQLite.Error.self) { _ = try handle.prepare(&rest) }
        #expect(syntax?.statement == "SELEKT 1")
        #expect(rest == "SELEKT 1")
    }

    @Test
    func `opening installs no setting of its own`() throws {
        let handle = try SQLite.Handle(filename: .memory)
        #expect(try integers(handle, "PRAGMA foreign_keys") == [0])
        #expect(try integers(handle, "PRAGMA case_sensitive_like") == [])
        #expect(try integers(handle, "SELECT 'a' LIKE 'A'") == [1])
        #expect(try integers(handle, "SELECT \"7\"") == [7])
        #expect(
            unsafe sqlite3_set_authorizer(handle.pointer, { _, _, _, _, _, _ in SQLITE_DENY }, nil) == SQLITE_OK
        )
        #expect(throws: SQLite.Error.self) { try run(handle, "SELECT 1") }
    }

    @Test
    func `closing a connection in place fails and keeps it open while a statement is open`() throws {
        var handle: SQLite.Handle? = try SQLite.Handle(filename: .memory)
        var rest: Substring = "SELECT 1"
        do {
            let statement = try handle?.prepare(&rest)
            let error = #expect(throws: SQLite.Error.self) { try SQLite.Handle.close(&handle) }
            #expect(error?.code == .busy)
            _ = consume statement
        }
        let open = handle != nil
        try SQLite.Handle.close(&handle)
        let closed = handle == nil
        #expect(open && closed)
        try SQLite.Handle.close(&handle)
    }

    @Test
    func `the statements of a C string are taken one by one, without a copy of the text`() throws {
        let handle = try SQLite.Handle(filename: .memory)
        let script = "CREATE TABLE t(x); -- note\nINSERT INTO t VALUES (1); SELEKT"
        try script.utf8CString.withUnsafeBufferPointer { buffer throws in
            guard let start = buffer.baseAddress else { return }
            var rest = unsafe start
            for _ in 1...2 {
                guard var statement = unsafe try handle.prepare(cString: &rest, options: .persistent) else {
                    Issue.record("no statement")
                    return
                }
                while try statement.step() != nil {}
            }
            let before = unsafe rest
            let error = #expect(throws: SQLite.Error.self) { _ = unsafe try handle.prepare(cString: &rest) }
            #expect(error?.statement == " SELEKT")
            #expect(unsafe rest == before)
        }
        try " -- only a note".utf8CString.withUnsafeBufferPointer { buffer throws in
            guard let start = buffer.baseAddress else { return }
            var rest = unsafe start
            if case .some = unsafe try handle.prepare(cString: &rest) { Issue.record("a note is no statement") }
        }
        #expect(try integers(handle, "SELECT x FROM t") == [1])
    }

    @Test
    func `a reset returns the failure of the last step, and nil where there is none`() throws {
        let handle = try SQLite.Handle(filename: .memory)
        try run(handle, "CREATE TABLE t(x UNIQUE); INSERT INTO t VALUES (1)")
        var statement = try prepare(handle, "INSERT INTO t VALUES (1)")
        #expect(throws: SQLite.Error.self) { _ = try statement.step() != nil }
        let failed = statement.reset()
        #expect(failed?.extendedCode == .constraint(.unique))
        var read = try prepare(handle, "SELECT 1")
        _ = try read.step() != nil
        let fine = read.reset()
        #expect(fine == nil)
    }

    @Test
    func `an empty blob is bound as an empty blob literal, not as zeroes`() throws {
        let handle = try SQLite.Handle(filename: .memory)
        var statement = try prepare(handle, "SELECT ?1")
        try statement.bind(blob: RawSpan(), at: 1)
        guard let expanded = unsafe sqlite3_expanded_sql(statement.pointer) else {
            Issue.record("no text")
            return
        }
        defer { unsafe sqlite3_free(expanded) }
        #expect(unsafe String(cString: expanded) == "SELECT x''")
    }

    @Test
    func `a connection and a statement are not Sendable`() {
        #expect(!Probe<SQLite.Handle>().isSendable)
        #expect(!Probe<SQLite.Statement>().isSendable)
        #expect(Probe<SQLite.Error>().isSendable)
    }

    @Test
    func `a statement outlives its closed connection`() throws {
        let handle = try SQLite.Handle(filename: .memory)
        var statement = try prepare(handle, "SELECT 9")
        handle.close()
        #expect(try first(&statement) == 9)
    }
}

#if os(Windows)
    private func folder() throws -> String {
        let name = "sqlite-handle-\(UInt64.random(in: .min ... .max))"
        guard unsafe _mkdir(name) == 0 else { throw SQLite.Error(extendedCode: .cannotOpen) }
        return name
    }

    private func delete(_ files: [String], in folder: String) {
        for file in files { _ = unsafe remove(file) }
        _ = unsafe _rmdir(folder)
    }

    private func exists(_ path: String) -> Bool {
        unsafe _access(path, 0) == 0
    }
#else
    private func folder() throws -> String {
        var template = Array("/tmp/sqlite-handle-XXXXXX".utf8CString)
        return try template.withUnsafeMutableBufferPointer { buffer throws in
            guard let start = buffer.baseAddress, let made = unsafe mkdtemp(start) else { throw SQLite.Error(extendedCode: .cannotOpen) }
            return unsafe String(cString: made)
        }
    }

    private func delete(_ files: [String], in folder: String) {
        for name in files + [folder] { _ = unsafe remove(name) }
    }

    private func exists(_ path: String) -> Bool {
        unsafe access(path, F_OK) == 0
    }
#endif

private func prepare(_ handle: borrowing SQLite.Handle, _ sql: String) throws -> SQLite.Statement {
    var rest = Substring(sql)
    guard let statement = try handle.prepare(&rest) else { throw SQLite.Error(extendedCode: .misuse) }
    return statement
}

private func run(_ handle: borrowing SQLite.Handle, _ script: String) throws {
    var rest = Substring(script)
    while !rest.isEmpty {
        guard var statement = try handle.prepare(&rest) else { continue }
        while try statement.step() != nil {}
    }
}

private func integers(_ handle: borrowing SQLite.Handle, _ sql: String) throws -> [Int64] {
    var statement = try prepare(handle, sql)
    var values: [Int64] = []
    while let row = try statement.step() {
        values.append(try row.integer(at: 0))
    }
    return values
}

private func first(_ statement: inout SQLite.Statement) throws -> Int64? {
    guard let row = try statement.step() else { return nil }
    return try row.integer(at: 0)
}

private func kind(_ statement: inout SQLite.Statement) throws -> SQLite.Statement.Row.Kind? {
    guard let row = try statement.step() else { return nil }
    return try row.kind(at: 0)
}

private struct Probe<Value: ~Copyable> {}

private protocol Unsent {}

extension Probe: Unsent where Value: ~Copyable {}

extension Unsent {
    var isSendable: Bool { false }
}

extension Probe where Value: Sendable & ~Copyable {
    var isSendable: Bool { true }
}
