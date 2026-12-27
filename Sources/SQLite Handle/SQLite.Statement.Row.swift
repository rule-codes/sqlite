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

    @inline(__always)
    package func position(_ index: Ordinal) throws(SQLite.Error) -> Position {
        Position(try index.position(below: unsafe SQLite.Statement.Columns(statement).width))
    }

    public func kind(at index: Ordinal) throws(SQLite.Error) -> Kind {
        kind(at: try position(index))
    }

    @inline(__always)
    package func kind(at position: Position) -> Kind {
        switch unsafe sqlite3_column_type(statement, position.column) {
        case SQLITE_INTEGER: .integer
        case SQLITE_FLOAT: .real
        case SQLITE_TEXT: .text
        case SQLITE_BLOB: .blob
        default: .null
        }
    }

    public func integer(at index: Ordinal) throws(SQLite.Error) -> Int64 {
        integer(at: try position(index))
    }

    @inline(__always)
    package func integer(at position: Position) -> Int64 {
        unsafe sqlite3_column_int64(statement, position.column)
    }

    public func real(at index: Ordinal) throws(SQLite.Error) -> Double {
        real(at: try position(index))
    }

    @inline(__always)
    package func real(at position: Position) -> Double {
        unsafe sqlite3_column_double(statement, position.column)
    }

    @_lifetime(borrow self)
    public func text(at index: Ordinal) throws(SQLite.Error) -> UTF8Span? {
        try text(at: position(index))
    }

    @_lifetime(borrow self)
    package func text(at position: Position) throws(SQLite.Error) -> UTF8Span? {
        guard kind(at: position) != .null else { return nil }
        let start = unsafe sqlite3_column_text(statement, position.column)
        guard let start = unsafe start else { throw SQLite.Error(extendedCode: .noMemory) }
        let span = unsafe Span(_unsafeStart: start, count: count(at: position))
        let text: UTF8Span
        do {
            text = try UTF8Span(validating: span)
        } catch {
            throw SQLite.Error(extendedCode: .mismatch, message: "column \(position.column) holds text that is not UTF-8")
        }
        return unsafe _overrideLifetime(text, borrowing: self)
    }

    @_lifetime(borrow self)
    public func blob(at index: Ordinal) throws(SQLite.Error) -> RawSpan? {
        blob(at: try position(index))
    }

    @_lifetime(borrow self)
    package func blob(at position: Position) -> RawSpan? {
        guard kind(at: position) != .null else { return nil }
        let start = unsafe sqlite3_column_blob(statement, position.column)
        guard let start = unsafe start else { return RawSpan() }
        let span = unsafe RawSpan(_unsafeStart: start, byteCount: count(at: position))
        return unsafe _overrideLifetime(span, borrowing: self)
    }

    @inline(__always)
    private func count(at position: Position) -> Int {
        Int(unsafe sqlite3_column_bytes(statement, position.column))
    }
}
