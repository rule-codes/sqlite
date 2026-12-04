public import SQL

extension SQL.QueryExpression
where QueryValue: _OptionalPromotable, QueryValue._Optionalized.Wrapped == String {
    /// The group's strings joined into one (`group_concat`), with SQLite's default separator `,` when
    /// `separator` is `nil`.
    public func joined(
        separator: (some SQL.QueryExpression)? = String?.none,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<String?> {
        SQL.AggregateFunctionExpression<String?>(
            "group_concat",
            separator.map { [queryFragment, $0.queryFragment] } ?? [queryFragment],
            filter: filter?.queryFragment
        )
    }

    @available(*, deprecated, renamed: "joined(separator:filter:)")
    public func groupConcat(
        _ separator: (some SQL.QueryExpression)? = String?.none,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<String?> {
        joined(separator: separator, filter: filter)
    }

    /// The group's strings, in `order`, joined into one (`group_concat`).
    public func joined(
        separator: (some SQL.QueryExpression)? = String?.none,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<String?> {
        SQL.AggregateFunctionExpression<String?>(
            "group_concat",
            separator.map { [queryFragment, $0.queryFragment] } ?? [queryFragment],
            order: order.queryFragment,
            filter: filter?.queryFragment
        )
    }

    @available(*, deprecated, renamed: "joined(separator:order:filter:)")
    public func groupConcat(
        _ separator: (some SQL.QueryExpression)? = String?.none,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<String?> {
        joined(separator: separator, order: order, filter: filter)
    }

    /// The group's strings, each distinct string once when `duplicates` is `.removed`, joined with `,`.
    public func joined(
        duplicates: SQLite.Duplicates,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<String?> {
        SQL.AggregateFunctionExpression<String?>(
            "group_concat",
            distinct: duplicates.isDistinct,
            [queryFragment],
            filter: filter?.queryFragment
        )
    }

    @available(*, deprecated, message: "rewrite: joined(duplicates: $0 ? .removed : .kept, filter: $1)")
    public func groupConcat(
        distinct isDistinct: Bool,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<String?> {
        joined(duplicates: isDistinct ? .removed : .kept, filter: filter)
    }

    /// The group's strings, in `order`, each distinct string once when `duplicates` is `.removed`.
    public func joined(
        duplicates: SQLite.Duplicates,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<String?> {
        SQL.AggregateFunctionExpression<String?>(
            "group_concat",
            distinct: duplicates.isDistinct,
            [queryFragment],
            order: order.queryFragment,
            filter: filter?.queryFragment
        )
    }

    @available(
        *,
        deprecated,
        message: "rewrite: joined(duplicates: $0 ? .removed : .kept, order: $1, filter: $2)"
    )
    public func groupConcat(
        distinct isDistinct: Bool,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<String?> {
        joined(duplicates: isDistinct ? .removed : .kept, order: order, filter: filter)
    }
}
