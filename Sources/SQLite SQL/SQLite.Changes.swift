#if SQL
    import ISO_9075_2
    public import SQL

    extension SQLite {
        public enum Changes {}
    }

    extension SQLite.Changes {
        public static var last: some SQL.Statement<Int> {
            SQL.Expression<Int>("SELECT changes()")
        }

        public static var total: some SQL.Statement<Int> {
            SQL.Expression<Int>("SELECT total_changes()")
        }
    }
#endif
