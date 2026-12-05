import ISO_9075_Foundation
public import SQL

extension SQL.QueryExpression where QueryValue: Codable & SQL.QueryBindable {
    @_disfavoredOverload
    public func json(
        group duplicates: SQLite.Duplicates,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSON.Representation<[QueryValue]>> {
        SQL.AggregateFunctionExpression(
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
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSON.Representation<[QueryValue]>> {
        SQL.AggregateFunctionExpression(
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

extension SQL.QueryExpression where QueryValue: Codable & SQL.QueryBindable {
    @_disfavoredOverload
    public func jsonb(
        group duplicates: SQLite.Duplicates,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONB.Representation<[QueryValue]>> {
        SQL.AggregateFunctionExpression(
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
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONB.Representation<[QueryValue]>> {
        SQL.AggregateFunctionExpression(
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
