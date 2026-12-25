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
    public var count: Int { Int(unsafe sqlite3_column_count(statement)) }

    public func name(at index: Ordinal) -> String {
        guard let name = unsafe sqlite3_column_name(statement, column(index)) else { return "" }
        return unsafe String(cString: name)
    }

    public func kind(at index: Ordinal) -> Kind {
        switch unsafe sqlite3_column_type(statement, column(index)) {
        case SQLITE_INTEGER: .integer
        case SQLITE_FLOAT: .real
        case SQLITE_TEXT: .text
        case SQLITE_BLOB: .blob
        default: .null
        }
    }

    public func integer(at index: Ordinal) -> Int64 {
        unsafe sqlite3_column_int64(statement, column(index))
    }

    public func real(at index: Ordinal) -> Double {
        unsafe sqlite3_column_double(statement, column(index))
    }

    @_lifetime(borrow self)
    public func text(at index: Ordinal) throws(SQLite.Error) -> UTF8Span? {
        let column = column(index)
        guard unsafe sqlite3_column_type(statement, column) != SQLITE_NULL else { return nil }
        let start = unsafe sqlite3_column_text(statement, column)
        let count = Int(unsafe sqlite3_column_bytes(statement, column))
        guard let start = unsafe start else { return unsafe UTF8Span(unchecked: Span(), isKnownASCII: true) }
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
    public func blob(at index: Ordinal) -> RawSpan? {
        let column = column(index)
        guard unsafe sqlite3_column_type(statement, column) != SQLITE_NULL else { return nil }
        let start = unsafe sqlite3_column_blob(statement, column)
        let count = Int(unsafe sqlite3_column_bytes(statement, column))
        guard let start = unsafe start else { return RawSpan() }
        let span = unsafe RawSpan(_unsafeStart: start, byteCount: count)
        return unsafe _overrideLifetime(span, borrowing: self)
    }

    private func column(_ index: Ordinal) -> Int32 {
        let position = Int(bitPattern: index)
        precondition(position >= 0 && position < count, "no column \(index)")
        return Int32(position)
    }
}
