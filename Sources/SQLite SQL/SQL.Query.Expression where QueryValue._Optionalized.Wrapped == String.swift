public import SQL

extension SQL.Query.Expression
where QueryValue: _OptionalPromotable, QueryValue._Optionalized.Wrapped == String {
    public func joined(
        separator: (some SQL.Query.Expression)? = String?.none,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<String?> {
        SQL.Query.Aggregate<String?>(
            "group_concat",
            separator.map { [queryFragment, $0.queryFragment] } ?? [queryFragment],
            filter: filter?.queryFragment
        )
    }

    public func joined(
        separator: (some SQL.Query.Expression)? = String?.none,
        order: some SQL.Query.Expression,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<String?> {
        SQL.Query.Aggregate<String?>(
            "group_concat",
            separator.map { [queryFragment, $0.queryFragment] } ?? [queryFragment],
            order: order.queryFragment,
            filter: filter?.queryFragment
        )
    }

    public func joined(
        duplicates: SQLite.Duplicates,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<String?> {
        SQL.Query.Aggregate<String?>(
            "group_concat",
            quantifier: duplicates.quantifier,
            [queryFragment],
            filter: filter?.queryFragment
        )
    }

    public func joined(
        duplicates: SQLite.Duplicates,
        order: some SQL.Query.Expression,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<String?> {
        SQL.Query.Aggregate<String?>(
            "group_concat",
            quantifier: duplicates.quantifier,
            [queryFragment],
            order: order.queryFragment,
            filter: filter?.queryFragment
        )
    }
}
