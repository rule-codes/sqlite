public import Ordinal
internal import SQLite_Handle_C_Library_Shims
public import SQLite_Handle_Error

extension SQLite.Statement {
    @safe
    public struct Columns: ~Escapable {
        private let statement: OpaquePointer

        @unsafe
        @_lifetime(immortal)
        init(_ statement: OpaquePointer) {
            unsafe self.statement = statement
        }
    }
}

@available(*, unavailable)
extension SQLite.Statement.Columns: Sendable {}

extension SQLite.Statement.Columns {
    public var count: Int { Int(unsafe sqlite3_column_count(statement)) }

    public func name(at index: Ordinal) -> String {
        guard let name = unsafe sqlite3_column_name(statement, position(index)) else { return "" }
        return unsafe String(cString: name)
    }

    public func declaration(at index: Ordinal) -> String? {
        guard let type = unsafe sqlite3_column_decltype(statement, position(index)) else { return nil }
        return unsafe String(cString: type)
    }

    private func position(_ index: Ordinal) -> Int32 {
        let position = Int(bitPattern: index)
        precondition(position >= 0 && position < count, "no column \(index)")
        return Int32(position)
    }
}
