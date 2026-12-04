public import SQL

extension SQLite.Pragma.Version {
    /// A number that changes when another connection commits a change to the database file.
    public enum Data {}
}

extension SQLite.Pragma.Version.Data {
    /// A statement that reads the data version as this connection sees it.
    public static var get: some SQL.Statement<Int> {
        SQL.Expression("PRAGMA data_version")
    }
}

extension SQLite.Pragma {
    @available(*, deprecated, renamed: "Version.Data")
    public typealias DataVersion = Version.Data
}
