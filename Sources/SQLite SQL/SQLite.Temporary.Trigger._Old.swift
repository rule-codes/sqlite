#if SQL
    import ISO_9075_2
    public import SQL
    import Time

    extension SQLite.Temporary.Trigger {
        public enum _Old: SQL.Alias {}
    }

    extension SQLite.Temporary.Trigger._Old {
        public static var name: String { "old" }
    }
#endif
