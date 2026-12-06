import ISO_9075_Foundation
public import SQL

extension SQL.Query.Expression where QueryValue: Codable & SQL.Query.Bindable {
    @_disfavoredOverload
    public func json(
        group duplicates: SQLite.Duplicates,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSON.Representation<[QueryValue]>> {
        SQL.Query.Aggregate(
            "json_group_array",
            distinct: duplicates.isDistinct,
            [queryFragment],
            filter: filter?.queryFragment
        )
    }

    public func json(
        group duplicates: SQLite.Duplicates,
        order: some SQL.Query.Expression,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSON.Representation<[QueryValue]>> {
        SQL.Query.Aggregate(
            "json_group_array",
            distinct: duplicates.isDistinct,
            [queryFragment],
            order: order.queryFragment,
            filter: filter?.queryFragment
        )
    }
}

extension SQL.Query.Expression where QueryValue: Codable & SQL.Query.Bindable {
    @_disfavoredOverload
    public func jsonb(
        group duplicates: SQLite.Duplicates,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSONB.Representation<[QueryValue]>> {
        SQL.Query.Aggregate(
            "jsonb_group_array",
            distinct: duplicates.isDistinct,
            [queryFragment],
            filter: filter?.queryFragment
        )
    }

    public func jsonb(
        group duplicates: SQLite.Duplicates,
        order: some SQL.Query.Expression,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSONB.Representation<[QueryValue]>> {
        SQL.Query.Aggregate(
            "jsonb_group_array",
            distinct: duplicates.isDistinct,
            [queryFragment],
            order: order.queryFragment,
            filter: filter?.queryFragment
        )
    }
}
