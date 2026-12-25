internal import SQLite_Handle_C_Library_Shims
public import SQLite_Handle_Error

extension SQLite.Error {
    @unsafe
    public init(connection: OpaquePointer, statement: String? = nil) {
        self.init(
            extendedCode: Code(rawValue: unsafe sqlite3_extended_errcode(connection)),
            message: unsafe String(cString: sqlite3_errmsg(connection)),
            statement: statement
        )
    }

    public init(code: Int32, statement: String? = nil) {
        self.init(
            extendedCode: Code(rawValue: code),
            message: unsafe String(cString: sqlite3_errstr(code)),
            statement: statement
        )
    }
}
