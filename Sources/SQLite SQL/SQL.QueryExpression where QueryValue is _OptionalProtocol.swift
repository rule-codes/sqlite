public import SQL

extension SQL.QueryExpression where QueryValue: SQL::_OptionalProtocol {
    public func ifnull<W>(
        _ other: some SQL.QueryExpression<W>
    ) -> some SQL.QueryExpression<W> where W == QueryValue.Wrapped {
        SQL.QueryFunction<W>("ifnull", self, other)
    }

    public func ifnull(
        _ other: some SQL.QueryExpression<QueryValue>
    ) -> some SQL.QueryExpression<QueryValue> {
        SQL.QueryFunction<QueryValue>("ifnull", self, other)
    }
}
