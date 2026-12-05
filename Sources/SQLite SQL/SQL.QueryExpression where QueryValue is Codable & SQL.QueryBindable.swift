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

    @_disfavoredOverload
    @available(*, deprecated, message: "rewrite: json(group: $0 ? .removed : .kept, filter: $1)")
    public func jsonGroupArray(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSON.Representation<[QueryValue]>> {
        self.json(group: isDistinct ? .removed : .kept, filter: filter)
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

    @available(*, deprecated, message: "rewrite: json(group: $0 ? .removed : .kept, order: $1, filter: $2)")
    public func jsonGroupArray(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSON.Representation<[QueryValue]>> {
        self.json(group: isDistinct ? .removed : .kept, order: order, filter: filter)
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

    @_disfavoredOverload
    @available(*, deprecated, message: "rewrite: jsonb(group: $0 ? .removed : .kept, filter: $1)")
    public func jsonbGroupArray(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONB.Representation<[QueryValue]>> {
        self.jsonb(group: isDistinct ? .removed : .kept, filter: filter)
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

    @available(*, deprecated, message: "rewrite: jsonb(group: $0 ? .removed : .kept, order: $1, filter: $2)")
    public func jsonbGroupArray(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONB.Representation<[QueryValue]>> {
        self.jsonb(group: isDistinct ? .removed : .kept, order: order, filter: filter)
    }
}
