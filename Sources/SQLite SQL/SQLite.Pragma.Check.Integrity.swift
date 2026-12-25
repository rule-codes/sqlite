#if SQL
    public import SQL

    extension SQLite.Pragma.Check {
        public enum Integrity {}
    }

    extension SQLite.Pragma.Check.Integrity {
        public static var get: some SQL.Statement<String> {
            SQL.Expression("PRAGMA integrity_check")
        }
    }
#endif
