public import SQL

extension SQL.QueryExpression where QueryValue == Bool {
    public func likelihood(
        _ probability: some SQL.QueryExpression<some FloatingPoint>
    ) -> some SQL.QueryExpression<QueryValue> {
        SQL.QueryFunction<QueryValue>("likelihood", self, probability)
    }

    public func likely() -> some SQL.QueryExpression<QueryValue> {
        SQL.QueryFunction<QueryValue>("likely", self)
    }

    public func unlikely() -> some SQL.QueryExpression<QueryValue> {
        SQL.QueryFunction<QueryValue>("unlikely", self)
    }
}
