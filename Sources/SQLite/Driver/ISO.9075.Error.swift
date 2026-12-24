public import ISO_9075_Call_Level_Interface
public import SQLite_SQL

extension ISO.`9075`.Error {
    public init(_ error: SQLite.Error) {
        self = .diagnostic(
            ISO.`9075`.Diagnostic(
                state: ISO.`9075`.Diagnostic.State(error.code),
                native: error.extendedCode.rawValue,
                message: error.message ?? error.description
            )
        )
    }
}
