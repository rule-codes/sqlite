#if SQL
    public import Byte
    public import ISO_9075_3
    public import SQLite_Handle
    public import SQLite_Handle_Error

    extension SQLite.Connection {
        @safe
        @frozen public struct Row: ISO.`9075`.`3`.Row, ~Escapable {
            public let columns: [String]
            private let row: SQLite.Statement.Row

            @_lifetime(copy row)
            init(_ core: borrowing SQLite.Connection.Core, row: SQLite.Statement.Row, columns: [String]) {
                self.row = row
                self.columns = columns
            }
        }
    }

    @available(*, unavailable)
    extension SQLite.Connection.Row: Sendable {}

    extension SQLite.Connection.Row {
        public func value(at index: Ordinal) throws(ISO.`9075`.`3`.Error) -> ISO.`9075`.`2`.Value {
            SQLite.Connection.Core.value(row, try position(index))
        }

        private func position(_ index: Ordinal) throws(ISO.`9075`.`3`.Error) -> SQLite.Statement.Row.Position {
            do throws(SQLite.Error) {
                return try row.position(index)
            } catch {
                throw .decoding("no column \(index)")
            }
        }

        @_lifetime(borrow self)
        public func bytes(at index: Ordinal) throws(ISO.`9075`.`3`.Error) -> Span<Byte>? {
            let position = try position(index)
            let kind = row.kind(at: position)
            guard kind == .blob || kind == .null else { throw .decoding("column \(index) holds no blob") }
            guard let bytes = row.blob(at: position) else { return nil }
            // SAFETY: `Byte` is a frozen struct of one `UInt8`: SQLite's bytes are laid out as an array of them.
            let buffer = bytes.withUnsafeBytes { unsafe $0 }
            let span = unsafe Span<Byte>(_unsafeElements: buffer.assumingMemoryBound(to: Byte.self))
            return unsafe _overrideLifetime(span, borrowing: self)
        }

        @_lifetime(borrow self)
        public func text(at index: Ordinal) throws(ISO.`9075`.`3`.Error) -> UTF8Span? {
            let position = try position(index)
            let kind = row.kind(at: position)
            guard kind == .text || kind == .null else { throw .decoding("column \(index) holds no text") }
            do throws(SQLite.Error) {
                guard let text = try row.text(at: position) else { return nil }
                return unsafe _overrideLifetime(text, borrowing: self)
            } catch {
                throw .decoding("column \(index) holds text that is not UTF-8")
            }
        }
    }
#endif
