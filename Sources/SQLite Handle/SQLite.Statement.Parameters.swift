internal import SQLite_C_Library_Shims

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

    public func name(at index: Int) -> String? {
        guard let name = unsafe sqlite3_bind_parameter_name(statement, Int32(clamping: index)) else { return nil }
        return unsafe String(cString: name)
    }

    public func index(named name: String) -> Int? {
        let index = unsafe sqlite3_bind_parameter_index(statement, name)
        return index == 0 ? nil : Int(index)
    }
}
