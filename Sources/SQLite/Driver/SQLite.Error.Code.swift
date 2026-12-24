public import ISO_9075_Call_Level_Interface
public import SQLite_SQL

extension SQLite.Error.Code {
    public init?(_ diagnostic: ISO.`9075`.Diagnostic) {
        guard let code = diagnostic.native else { return nil }
        self.init(rawValue: code)
    }

    public init?(_ error: ISO.`9075`.Error) {
        guard case .diagnostic(let diagnostic) = error else { return nil }
        self.init(diagnostic)
    }
}
