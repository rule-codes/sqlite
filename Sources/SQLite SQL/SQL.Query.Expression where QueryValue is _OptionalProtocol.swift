#if SQL
    public import SQL

    extension SQL.Query.Expression where QueryValue: SQL::_OptionalProtocol {
        public func ifnull<W>(
            _ other: some SQL.Query.Expression<W>
        ) -> some SQL.Query.Expression<W> where W == QueryValue.Wrapped {
            SQL.Query.Function<W>("ifnull", self, other)
        }

        public func ifnull(
            _ other: some SQL.Query.Expression<QueryValue>
        ) -> some SQL.Query.Expression<QueryValue> {
            SQL.Query.Function<QueryValue>("ifnull", self, other)
        }
    }
#endif
