public import SQL

extension SQLite.Pragma.Check {
    /// Checks a database's low-level consistency without verifying UNIQUE constraints or index contents.
    public enum Quick {}
}

extension SQLite.Pragma.Check.Quick {
    /// A statement that returns each detected problem, or a single `"ok"` row when none are found.
    public static var get: some SQL.Statement<String> {
        SQL.Expression("PRAGMA quick_check")
    }
}

extension SQLite.Pragma {
    @available(*, deprecated, renamed: "Check.Quick")
    public typealias QuickCheck = Check.Quick
}
