internal import SQLite_Handle_C_Library_Shims
public import SQLite_Handle_Error

extension SQLite {
    @safe
    public struct Handle: ~Copyable {
        @unsafe public let pointer: OpaquePointer

        public init(filename: Filename, options: Options = [.readwrite, .create]) throws(SQLite.Error) {
            var opened: OpaquePointer?
            let code = unsafe sqlite3_open_v2(filename.rawValue, &opened, options.bits, nil)
            guard code == SQLITE_OK, let opened = unsafe opened else {
                let error = unsafe SQLite.Error(connection: opened)
                unsafe sqlite3_close_v2(opened)
                throw SQLite.Error(extendedCode: error.extendedCode, message: error.message.map { "\($0): \(filename)" })
            }
            unsafe self.pointer = opened
        }

        deinit {
            unsafe sqlite3_close_v2(pointer)
        }
    }
}

@available(*, unavailable)
extension SQLite.Handle: Sendable {}

extension SQLite.Handle {
    public consuming func close() {}

    public static func close(_ handle: inout Self?) throws(SQLite.Error) {
        guard let pointer = unsafe handle?.pointer else { return }
        guard unsafe sqlite3_close(pointer) == SQLITE_OK else { throw unsafe SQLite.Error(connection: pointer) }
        handle.take()?.abandon()
    }

    public var changes: Int { Int(unsafe sqlite3_changes64(pointer)) }

    public var totalChanges: Int { Int(unsafe sqlite3_total_changes64(pointer)) }

    public var lastInsertedRowID: Int64 { unsafe sqlite3_last_insert_rowid(pointer) }

    public var isInsideTransaction: Bool { unsafe sqlite3_get_autocommit(pointer) == 0 }

    private consuming func abandon() {
        discard self
    }

    public func interrupt() {
        unsafe sqlite3_interrupt(pointer)
    }

    package static func length(of count: Int) throws(SQLite.Error) -> Int32 {
        guard let length = Int32(exactly: count) else {
            throw SQLite.Error(extendedCode: .tooBig, message: "a statement of \(count) bytes")
        }
        return length
    }

    public func prepare(
        _ sql: inout Substring,
        options: SQLite.Statement.Options = []
    ) throws(SQLite.Error) -> SQLite.Statement? {
        let length = try Self.length(of: sql.utf8.count)
        var prepared: OpaquePointer?
        let (code, consumed): (Int32, Int) = sql.withUTF8 { utf8 in
            unsafe utf8.withMemoryRebound(to: CChar.self) { characters in
                var tail: UnsafePointer<CChar>?
                let code = unsafe sqlite3_prepare_v3(
                    pointer,
                    characters.baseAddress,
                    length,
                    options.bits,
                    &prepared,
                    &tail
                )
                guard let tail = unsafe tail, let start = characters.baseAddress else { return (code, characters.count) }
                let consumed = unsafe start.distance(to: tail)
                let ended = consumed < characters.count && (unsafe tail.pointee) == 0
                return (code, ended ? characters.count : consumed)
            }
        }
        guard code == SQLITE_OK else {
            throw unsafe SQLite.Error(connection: pointer, statement: String(sql))
        }
        sql = Substring(sql.utf8.dropFirst(consumed))
        guard let prepared = unsafe prepared else { return nil }
        return unsafe SQLite.Statement(prepared)
    }

    @unsafe
    public func prepare(
        cString sql: inout UnsafePointer<CChar>,
        options: SQLite.Statement.Options = []
    ) throws(SQLite.Error) -> SQLite.Statement? {
        var prepared: OpaquePointer?
        var tail: UnsafePointer<CChar>?
        let code = unsafe sqlite3_prepare_v3(pointer, sql, -1, options.bits, &prepared, &tail)
        guard code == SQLITE_OK else {
            throw unsafe SQLite.Error(connection: pointer, statement: String(cString: sql))
        }
        if let tail = unsafe tail { unsafe sql = tail }
        guard let prepared = unsafe prepared else { return nil }
        return unsafe SQLite.Statement(prepared)
    }
}
