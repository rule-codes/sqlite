public import SQL

extension SQLite.Pragma.Version {
    @frozen public enum Data {}
}

extension SQLite.Pragma.Version.Data {
    public static var get: some SQL.Statement<Int> {
        SQL.Expression("PRAGMA data_version")
    }
}
