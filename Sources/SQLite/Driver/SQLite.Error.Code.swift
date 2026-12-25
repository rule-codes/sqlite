#if SQL
    public import ISO_9075_3
    public import SQLite_SQL

    extension SQLite.Error.Code {
        public init?(_ diagnostic: ISO.`9075`.`3`.Diagnostic) {
            guard let code = diagnostic.native else { return nil }
            self.init(rawValue: code)
        }

        public init?(_ error: ISO.`9075`.`3`.Error) {
            guard case .diagnostic(let diagnostic) = error else { return nil }
            self.init(diagnostic)
        }
    }
#endif
