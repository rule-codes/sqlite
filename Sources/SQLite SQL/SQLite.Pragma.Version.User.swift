public import SQL

extension SQLite.Pragma.Version {
    /// An application-defined integer stored in the database header.
    public enum User {}
}

extension SQLite.Pragma.Version.User {
    /// A statement that reads the application-defined version.
    public static var get: some SQL.Statement<Int> {
        SQL.Expression("PRAGMA user_version")
    }

    /// Returns a statement that writes the application-defined version.
    public static func set(_ version: some BinaryInteger) -> some SQL.Statement<()> {
        SQL.Expression("PRAGMA user_version = \(raw: String(version))")
    }
}

extension SQLite.Pragma {
    @available(*, deprecated, renamed: "Version.User")
    public typealias UserVersion = Version.User
}
