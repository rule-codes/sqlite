public import SQL

extension SQL.Query.Expression
where QueryValue: _OptionalPromotable, QueryValue._Optionalized.Wrapped == String {
    /// The group's strings joined into one (`group_concat`), with SQLite's default separator `,` when
    /// `separator` is `nil`.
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

    /// The group's strings, in `order`, joined into one (`group_concat`).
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

    /// The group's strings, each distinct string once when `duplicates` is `.removed`, joined with `,`.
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

    /// The group's strings, in `order`, each distinct string once when `duplicates` is `.removed`.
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
