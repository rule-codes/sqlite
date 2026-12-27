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
    public var count: Int { Int(width) }

    var width: Int32 { unsafe sqlite3_column_count(statement) }

    public func name(at index: Ordinal) throws(SQLite.Error) -> String {
        guard let name = unsafe sqlite3_column_name(statement, try index.position(below: width)) else { throw SQLite.Error(extendedCode: .noMemory) }
        return unsafe String(cString: name)
    }

    public func declaration(at index: Ordinal) throws(SQLite.Error) -> String? {
        guard let type = unsafe sqlite3_column_decltype(statement, try index.position(below: width)) else { return nil }
        return unsafe String(cString: type)
    }
}
