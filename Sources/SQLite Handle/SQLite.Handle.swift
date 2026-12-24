internal import SQLite_C_Library_Shims

extension SQLite {
    @safe
    public struct Handle: ~Copyable {
        @unsafe public let pointer: OpaquePointer

        public init(path: String, options: Options = [.readwrite, .create]) throws(SQLite.Error) {
            var opened: OpaquePointer?
            let code = unsafe sqlite3_open_v2(path, &opened, options.bits, nil)
            guard code == SQLITE_OK, let opened = unsafe opened else {
                let error =
                    unsafe opened.map { unsafe SQLite.Error(connection: $0) } ?? SQLite.Error(code: code)
                unsafe sqlite3_close_v2(opened)
                throw SQLite.Error(extendedCode: error.extendedCode, message: error.message.map { "\($0): \(path)" })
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

    public var changes: Int { Int(unsafe sqlite3_changes64(pointer)) }

    public var totalChanges: Int { Int(unsafe sqlite3_total_changes64(pointer)) }

    public var lastInsertedRowID: Int64 { unsafe sqlite3_last_insert_rowid(pointer) }

    public var isInsideTransaction: Bool { unsafe sqlite3_get_autocommit(pointer) == 0 }

    public func interrupt() {
        unsafe sqlite3_interrupt(pointer)
    }

    public func prepare(
        _ sql: inout Substring,
        options: SQLite.Statement.Options = []
    ) throws(SQLite.Error) -> SQLite.Statement? {
        var prepared: OpaquePointer?
        let (code, consumed): (Int32, Int) = sql.withUTF8 { utf8 in
            unsafe utf8.withMemoryRebound(to: CChar.self) { characters in
                var tail: UnsafePointer<CChar>?
                let code = unsafe sqlite3_prepare_v3(
                    pointer,
                    characters.baseAddress,
                    Int32(characters.count),
                    options.bits,
                    &prepared,
                    &tail
                )
                guard let tail = unsafe tail, let start = characters.baseAddress else { return (code, characters.count) }
                let consumed = unsafe start.distance(to: tail)
                let ended = consumed < characters.count && (unsafe characters[consumed]) == 0
                return (code, ended ? characters.count : consumed)
            }
        }
        guard code == SQLITE_OK else {
            unsafe sqlite3_finalize(prepared)
            throw unsafe SQLite.Error(connection: pointer, statement: String(sql))
        }
        sql = Substring(sql.utf8.dropFirst(consumed))
        guard let prepared = unsafe prepared else { return nil }
        return unsafe SQLite.Statement(prepared)
    }
}
