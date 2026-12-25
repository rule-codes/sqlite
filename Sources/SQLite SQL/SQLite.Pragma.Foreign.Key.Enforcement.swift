#if SQL
    public import SQL

    extension SQLite.Pragma.Foreign.Key {
        public enum Enforcement {}
    }

    extension SQLite.Pragma.Foreign.Key.Enforcement {
        public static var get: some SQL.Statement<Bool> {
            SQL.Expression("PRAGMA foreign_keys")
        }

        public static func set(_ setting: SQLite.Pragma.Setting) -> some SQL.Statement<()> {
            SQL.Expression("PRAGMA foreign_keys = \(raw: setting.value)")
        }
    }
#endif
