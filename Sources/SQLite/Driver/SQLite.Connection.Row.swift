public import Byte
public import ISO_9075_3
public import SQLite_SQL
internal import SQLite_Shims

extension SQLite.Connection {
    @safe
    @frozen public struct Row: ISO.`9075`.`3`.Row, ~Escapable {
        public let columns: [String]
        private let statement: OpaquePointer
        private let count: Int32

        @unsafe
        @_lifetime(borrow core)
        init(_ core: borrowing SQLite.Connection.Core, statement: OpaquePointer, columns: [String]) {
            unsafe self.statement = statement
            self.columns = columns
            self.count = Int32(columns.count)
        }
    }
}

@available(*, unavailable)
extension SQLite.Connection.Row: Sendable {}

extension SQLite.Connection.Row {
    public func value(at index: Ordinal) throws(ISO.`9075`.`3`.Error) -> ISO.`9075`.`2`.Value {
        unsafe SQLite.Connection.Core.value(statement, try column(index))
    }

    var values: [ISO.`9075`.`2`.Value] {
        (0..<count).map { unsafe SQLite.Connection.Core.value(statement, $0) }
    }

    @_lifetime(borrow self)
    public func bytes(at index: Ordinal) throws(ISO.`9075`.`3`.Error) -> Span<Byte>? {
        let column = try column(index)
        switch unsafe sqlite3_column_type(statement, column) {
        case SQLITE_NULL: return nil

        case SQLITE_BLOB:
            let count = Int(unsafe sqlite3_column_bytes(statement, column))
            // SAFETY: `Byte` is a frozen struct of one `UInt8`: SQLite's bytes are laid out as an array of them.
            let start = unsafe sqlite3_column_blob(statement, column)?.assumingMemoryBound(to: Byte.self)
            guard let start = unsafe start else { return Span() }
            let span = unsafe Span(_unsafeStart: start, count: count)
            return unsafe _overrideLifetime(span, borrowing: self)

        default: throw .decoding("column \(index) holds no blob")
        }
    }

    @_lifetime(borrow self)
    public func text(at index: Ordinal) throws(ISO.`9075`.`3`.Error) -> UTF8Span? {
        let column = try column(index)
        switch unsafe sqlite3_column_type(statement, column) {
        case SQLITE_NULL: return nil

        case SQLITE_TEXT:
            let start = unsafe sqlite3_column_text(statement, column)
            let count = Int(unsafe sqlite3_column_bytes(statement, column))
            guard let start = unsafe start else { return unsafe UTF8Span(unchecked: Span(), isKnownASCII: true) }
            let span = unsafe Span(_unsafeStart: start, count: count)
            let text: UTF8Span
            do {
                text = try UTF8Span(validating: span)
            } catch {
                throw .decoding("column \(index) holds text that is not UTF-8")
            }
            return unsafe _overrideLifetime(text, borrowing: self)

        default: throw .decoding("column \(index) holds no text")
        }
    }

    private func column(_ index: Ordinal) throws(ISO.`9075`.`3`.Error) -> Int32 {
        let position: Int
        do throws(Ordinal.Error) {
            position = try Int(index)
        } catch {
            throw .decoding("no column \(index)")
        }
        guard position < Int(count) else { throw .decoding("no column \(index)") }
        return Int32(position)
    }
}
