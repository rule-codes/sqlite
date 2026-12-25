#if SQL
    public import ISO_9075_3
    public import SQLite_SQL

    extension ISO.`9075`.`3`.Error {
        public init(_ error: SQLite.Error) {
            self = .diagnostic(
                ISO.`9075`.`3`.Diagnostic(
                    state: ISO.`9075`.`3`.Diagnostic.State(error.code),
                    native: error.extendedCode.rawValue,
                    message: error.message ?? error.description
                )
            )
        }
    }
#endif
