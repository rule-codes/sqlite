#if SQL
    public import SQL

    extension SQLite.Pragma.Version {
        public enum User {}
    }

    extension SQLite.Pragma.Version.User {
        public static var get: some SQL.Statement<Int> {
            SQL.Expression("PRAGMA user_version")
        }

        public static func set(_ version: some BinaryInteger) -> some SQL.Statement<()> {
            SQL.Expression("PRAGMA user_version = \(raw: String(version))")
        }
    }
#endif
