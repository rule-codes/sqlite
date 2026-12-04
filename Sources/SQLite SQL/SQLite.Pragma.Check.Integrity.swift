public import SQL

extension SQLite.Pragma.Check {
    /// Checks a database's low-level formatting and consistency.
    public enum Integrity {}
}

extension SQLite.Pragma.Check.Integrity {
    /// A statement that returns each detected problem, or a single `"ok"` row when none are found.
    ///
    /// This check does not report foreign-key violations.
    public static var get: some SQL.Statement<String> {
        SQL.Expression("PRAGMA integrity_check")
    }
}

extension SQLite.Pragma {
    @available(*, deprecated, renamed: "Check.Integrity")
    public typealias IntegrityCheck = Check.Integrity
}
