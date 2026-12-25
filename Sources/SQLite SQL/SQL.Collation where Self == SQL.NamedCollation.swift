#if SQL
    public import SQL

    extension SQL.Collation where Self == SQL.Collations.Named {
        public static var binary: Self { Self("BINARY") }

        public static var nocase: Self { Self("NOCASE") }

        public static var rtrim: Self { Self("RTRIM") }
    }
#endif
