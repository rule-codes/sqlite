public import Ordinal
internal import SQLite_Handle_C_Library_Shims
public import SQLite_Handle_Error

extension SQLite.Statement {
    @safe
    public struct Row: ~Escapable {
        private let statement: OpaquePointer

        @unsafe
        @_lifetime(immortal)
        init(_ statement: OpaquePointer) {
            unsafe self.statement = statement
        }
    }
}

@available(*, unavailable)
extension SQLite.Statement.Row: Sendable {}

extension SQLite.Statement.Row {
    public var count: Int { unsafe SQLite.Statement.Columns(statement).count }

    public func name(at index: Ordinal) throws(SQLite.Error) -> String {
        try unsafe SQLite.Statement.Columns(statement).name(at: index)
    }

    public func kind(at index: Ordinal) throws(SQLite.Error) -> Kind {
        switch unsafe sqlite3_column_type(statement, try column(index)) {
        case SQLITE_INTEGER: .integer
        case SQLITE_FLOAT: .real
        case SQLITE_TEXT: .text
        case SQLITE_BLOB: .blob
        default: .null
        }
    }

    public func integer(at index: Ordinal) throws(SQLite.Error) -> Int64 {
        unsafe sqlite3_column_int64(statement, try column(index))
    }

    public func real(at index: Ordinal) throws(SQLite.Error) -> Double {
        unsafe sqlite3_column_double(statement, try column(index))
    }

    @_lifetime(borrow self)
    public func text(at index: Ordinal) throws(SQLite.Error) -> UTF8Span? {
        let column = try column(index)
        guard unsafe sqlite3_column_type(statement, column) != SQLITE_NULL else { return nil }
        let start = unsafe sqlite3_column_text(statement, column)
        let count = Int(unsafe sqlite3_column_bytes(statement, column))
        guard let start = unsafe start else { throw SQLite.Error(extendedCode: .noMemory) }
        let span = unsafe Span(_unsafeStart: start, count: count)
        let text: UTF8Span
        do {
            text = try UTF8Span(validating: span)
        } catch {
            throw SQLite.Error(extendedCode: .mismatch, message: "column \(index) holds text that is not UTF-8")
        }
        return unsafe _overrideLifetime(text, borrowing: self)
    }

    @_lifetime(borrow self)
    public func blob(at index: Ordinal) throws(SQLite.Error) -> RawSpan? {
        let column = try column(index)
        guard unsafe sqlite3_column_type(statement, column) != SQLITE_NULL else { return nil }
        let start = unsafe sqlite3_column_blob(statement, column)
        let count = Int(unsafe sqlite3_column_bytes(statement, column))
        guard let start = unsafe start else { return RawSpan() }
        let span = unsafe RawSpan(_unsafeStart: start, byteCount: count)
        return unsafe _overrideLifetime(span, borrowing: self)
    }

    private func column(_ index: Ordinal) throws(SQLite.Error) -> Int32 {
        try index.position(below: unsafe SQLite.Statement.Columns(statement).width)
    }
}
