#if SQL
    public import SQL

    extension SQLite.Pragma.Foreign.Key {
        public enum Deferral {}
    }

    extension SQLite.Pragma.Foreign.Key.Deferral {
        public static var get: some SQL.Statement<Bool> {
            SQL.Expression("PRAGMA defer_foreign_keys")
        }

        public static func set(_ setting: SQLite.Pragma.Setting) -> some SQL.Statement<()> {
            SQL.Expression("PRAGMA defer_foreign_keys = \(raw: setting.value)")
        }
    }
#endif
