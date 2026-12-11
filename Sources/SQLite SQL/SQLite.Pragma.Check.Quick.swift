public import SQL

extension SQLite.Pragma.Check {
    @frozen public enum Quick {}
}

extension SQLite.Pragma.Check.Quick {
    public static var get: some SQL.Statement<String> {
        SQL.Expression("PRAGMA quick_check")
    }
}
