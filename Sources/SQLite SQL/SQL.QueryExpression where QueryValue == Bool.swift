public import SQL

extension SQL.Query.Expression where QueryValue == Bool {
    public func likelihood(
        _ probability: some SQL.Query.Expression<some FloatingPoint>
    ) -> some SQL.Query.Expression<QueryValue> {
        SQL.Query.Function<QueryValue>("likelihood", self, probability)
    }

    public func likely() -> some SQL.Query.Expression<QueryValue> {
        SQL.Query.Function<QueryValue>("likely", self)
    }

    public func unlikely() -> some SQL.Query.Expression<QueryValue> {
        SQL.Query.Function<QueryValue>("unlikely", self)
    }
}
