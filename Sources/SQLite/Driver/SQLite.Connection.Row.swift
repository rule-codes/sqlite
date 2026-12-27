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
            let column = try column(index)
            do throws(SQLite.Error) {
                return try SQLite.Connection.Core.value(row, column)
            } catch {
                throw ISO.`9075`.`3`.Error(error)
            }
        }

        private func kind(at column: Ordinal) throws(ISO.`9075`.`3`.Error) -> SQLite.Statement.Row.Kind {
            do throws(SQLite.Error) {
                return try row.kind(at: column)
            } catch {
                throw ISO.`9075`.`3`.Error(error)
            }
        }

        @_lifetime(borrow self)
        public func bytes(at index: Ordinal) throws(ISO.`9075`.`3`.Error) -> Span<Byte>? {
            let column = try column(index)
            switch try kind(at: column) {
            case .null: return nil

            case .blob:
                let blob: RawSpan?
                do throws(SQLite.Error) {
                    blob = try row.blob(at: column)
                } catch {
                    throw ISO.`9075`.`3`.Error(error)
                }
                guard let bytes = blob else { return nil }
                // SAFETY: `Byte` is a frozen struct of one `UInt8`: SQLite's bytes are laid out as an array of them.
                let buffer = bytes.withUnsafeBytes { unsafe $0 }
                let span = unsafe Span<Byte>(_unsafeElements: buffer.assumingMemoryBound(to: Byte.self))
                return unsafe _overrideLifetime(span, borrowing: self)

            default: throw .decoding("column \(index) holds no blob")
            }
        }

        @_lifetime(borrow self)
        public func text(at index: Ordinal) throws(ISO.`9075`.`3`.Error) -> UTF8Span? {
            let column = try column(index)
            switch try kind(at: column) {
            case .null: return nil

            case .text:
                do throws(SQLite.Error) {
                    guard let text = try row.text(at: column) else { return nil }
                    return unsafe _overrideLifetime(text, borrowing: self)
                } catch {
                    throw .decoding("column \(index) holds text that is not UTF-8")
                }

            default: throw .decoding("column \(index) holds no text")
            }
        }

        private func column(_ index: Ordinal) throws(ISO.`9075`.`3`.Error) -> Ordinal {
            guard index < Ordinal(UInt(columns.count)) else { throw .decoding("no column \(index)") }
            return index
        }
    }
#endif
