#if SQL
    import ISO_9075_2
    public import SQL
    import Time

    extension SQLite.Temporary.Trigger {
        public enum _New: SQL.Alias {}
    }

    extension SQLite.Temporary.Trigger._New {
        public static var name: String { "new" }
    }
#endif
