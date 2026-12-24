internal import SQLite_C_Library_Shims

extension SQLite.Error {
    @unsafe
    package init(connection: OpaquePointer, statement: String? = nil) {
        self.init(
            extendedCode: Code(rawValue: unsafe sqlite3_extended_errcode(connection)),
            message: unsafe String(cString: sqlite3_errmsg(connection)),
            statement: statement
        )
    }

    package init(code: Int32, statement: String? = nil) {
        self.init(
            extendedCode: Code(rawValue: code),
            message: unsafe String(cString: sqlite3_errstr(code)),
            statement: statement
        )
    }
}
