public import SQL

extension SQL.QueryExpression
where QueryValue: _OptionalPromotable, QueryValue._Optionalized.Wrapped: Numeric {
    public func total(
        duplicates: SQLite.Duplicates = .kept,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<Double> {
        SQL.AggregateFunctionExpression<Double>(
            "total",
            distinct: duplicates.isDistinct,
            [queryFragment],
            filter: filter?.queryFragment
        )
    }

    @available(*, deprecated, message: "rewrite: total(duplicates: $0 ? .removed : .kept, filter: $1)")
    public func total(
        distinct isDistinct: Bool,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<Double> {
        total(duplicates: isDistinct ? .removed : .kept, filter: filter)
    }
}

extension SQL.QueryExpression
where QueryValue: _OptionalPromotable, QueryValue._Optionalized.Wrapped: Numeric {
    public func sign() -> some SQL.QueryExpression<QueryValue> {
        SQL.QueryFunction<QueryValue>("sign", self)
    }
}
