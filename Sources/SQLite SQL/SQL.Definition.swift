#if SQL
    public import SQL

    extension SQL.Definition {
        public var rowid: some SQL.Query.Expression<Int> {
            SQL.Expression(
                """
                \(QueryValue.self)."rowid"
                """
            )
        }
    }
#endif
