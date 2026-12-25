public import Ordinal
internal import SQLite_Handle_C_Library_Shims
public import SQLite_Handle_Error

extension SQLite.Statement {
    @safe
    public struct Parameters: ~Escapable {
        private let statement: OpaquePointer

        @unsafe
        @_lifetime(immortal)
        init(_ statement: OpaquePointer) {
            unsafe self.statement = statement
        }
    }
}

@available(*, unavailable)
extension SQLite.Statement.Parameters: Sendable {}

extension SQLite.Statement.Parameters {
    public var count: Int { Int(unsafe sqlite3_bind_parameter_count(statement)) }

    public func name(at index: Ordinal) -> String? {
        guard let name = unsafe sqlite3_bind_parameter_name(statement, Int32(clamping: Int(bitPattern: index))) else { return nil }
        return unsafe String(cString: name)
    }

    public func index(named name: String) -> Ordinal? {
        let index = unsafe sqlite3_bind_parameter_index(statement, name)
        return index == 0 ? nil : Ordinal(UInt(index))
    }
}
