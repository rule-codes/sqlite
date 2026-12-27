internal import SQLite_Handle_C_Library_Shims
public import SQLite_Handle_Error

extension SQLite.Error {
    @unsafe
    public init(connection: OpaquePointer?, statement: String? = nil) {
        self.init(
            extendedCode: Code(rawValue: unsafe sqlite3_extended_errcode(connection)),
            message: unsafe sqlite3_errmsg(connection).map { unsafe String(cString: $0) },
            statement: statement
        )
    }

    public init(code: Int32, statement: String? = nil) {
        self.init(
            extendedCode: Code(rawValue: code),
            message: unsafe sqlite3_errstr(code).map { unsafe String(cString: $0) },
            statement: statement
        )
    }
}
