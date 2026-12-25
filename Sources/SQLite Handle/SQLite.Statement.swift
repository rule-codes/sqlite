public import Cardinal
public import Ordinal
internal import SQLite_Handle_C_Library_Shims
public import SQLite_Handle_Error

extension SQLite {
    @safe
    public struct Statement: ~Copyable {
        @unsafe public let pointer: OpaquePointer

        @unsafe
        init(_ pointer: OpaquePointer) {
            unsafe self.pointer = pointer
        }

        deinit {
            unsafe sqlite3_finalize(pointer)
        }
    }
}

@available(*, unavailable)
extension SQLite.Statement: Sendable {}

extension SQLite.Statement {
    public consuming func finalize() throws(SQLite.Error) {
        let connection = unsafe sqlite3_db_handle(pointer)
        let code = unsafe sqlite3_finalize(pointer)
        discard self
        guard code == SQLITE_OK else {
            guard let connection = unsafe connection else { throw SQLite.Error(code: code) }
            throw unsafe SQLite.Error(connection: connection)
        }
    }

    public var sql: String {
        guard let text = unsafe sqlite3_sql(pointer) else { return "" }
        return unsafe String(cString: text)
    }

    public var isReadonly: Bool { unsafe sqlite3_stmt_readonly(pointer) != 0 }

    public var isBusy: Bool { unsafe sqlite3_stmt_busy(pointer) != 0 }

    @_lifetime(&self)
    public mutating func step() throws(SQLite.Error) -> Row? {
        switch unsafe sqlite3_step(pointer) {
        case SQLITE_ROW:
            let row = unsafe Row(pointer)
            return unsafe _overrideLifetime(row, mutating: &self)

        case SQLITE_DONE: return nil

        default: throw failure()
        }
    }

    @discardableResult
    public mutating func reset() -> SQLite.Error? {
        unsafe sqlite3_reset(pointer) == SQLITE_OK ? nil : failure()
    }

    public mutating func unbind() {
        unsafe sqlite3_clear_bindings(pointer)
    }

    private func failure() -> SQLite.Error {
        guard let connection = unsafe sqlite3_db_handle(pointer) else {
            return SQLite.Error(extendedCode: .misuse, statement: sql)
        }
        return unsafe SQLite.Error(connection: connection, statement: sql)
    }
}

extension SQLite.Statement {
    public var parameters: Parameters {
        @_lifetime(borrow self)
        borrowing get { unsafe _overrideLifetime(Parameters(pointer), borrowing: self) }
    }

    public var columns: Columns {
        @_lifetime(borrow self)
        borrowing get { unsafe _overrideLifetime(Columns(pointer), borrowing: self) }
    }
}

extension SQLite.Statement {
    public mutating func bind(null index: Ordinal) throws(SQLite.Error) {
        try check(unsafe sqlite3_bind_null(pointer, Int32(clamping: Int(bitPattern: index))))
    }

    public mutating func bind(integer value: Int64, at index: Ordinal) throws(SQLite.Error) {
        try check(unsafe sqlite3_bind_int64(pointer, Int32(clamping: Int(bitPattern: index)), value))
    }

    public mutating func bind(real value: Double, at index: Ordinal) throws(SQLite.Error) {
        try check(unsafe sqlite3_bind_double(pointer, Int32(clamping: Int(bitPattern: index)), value))
    }

    public mutating func bind(text value: String, at index: Ordinal) throws(SQLite.Error) {
        var text = value
        let code = text.withUTF8 { utf8 in
            unsafe utf8.withMemoryRebound(to: CChar.self) {
                unsafe sqlite3_bind_text64(
                    pointer,
                    Int32(clamping: Int(bitPattern: index)),
                    $0.baseAddress,
                    sqlite3_uint64($0.count),
                    Self.transient,
                    UInt8(SQLITE_UTF8)
                )
            }
        }
        try check(code)
    }

    public mutating func bind(blob value: RawSpan, at index: Ordinal) throws(SQLite.Error) {
        guard !value.isEmpty else { return try bindEmptyBlob(at: index) }
        let code = value.withUnsafeBytes {
            unsafe sqlite3_bind_blob64(
                pointer,
                Int32(clamping: Int(bitPattern: index)),
                $0.baseAddress,
                sqlite3_uint64($0.count),
                Self.transient
            )
        }
        try check(code)
    }

    private mutating func bindEmptyBlob(at index: Ordinal) throws(SQLite.Error) {
        var nothing: UInt8 = 0
        let code = unsafe sqlite3_bind_blob64(pointer, Int32(clamping: Int(bitPattern: index)), &nothing, 0, Self.transient)
        try check(code)
    }

    public mutating func bind(zeroes count: Cardinal, at index: Ordinal) throws(SQLite.Error) {
        try check(unsafe sqlite3_bind_zeroblob64(pointer, Int32(clamping: Int(bitPattern: index)), sqlite3_uint64(UInt(count))))
    }

    private static var transient: sqlite3_destructor_type { unsafe unsafeBitCast(-1, to: sqlite3_destructor_type.self) }

    private func check(_ code: Int32) throws(SQLite.Error) {
        guard code == SQLITE_OK else { throw failure() }
    }
}
