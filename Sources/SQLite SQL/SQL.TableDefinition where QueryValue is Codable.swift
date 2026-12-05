import ISO_9075_Foundation
public import SQL

extension SQL.Definition where QueryValue: Codable {
    @_disfavoredOverload
    public func json(
        group duplicates: SQLite.Duplicates,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSON.Representation<[QueryValue]>> {
        SQL.Query.Aggregate(
            "json_group_array",
            distinct: duplicates.isDistinct,
            [json.queryFragment],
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

    @_disfavoredOverload
    public func json(
        group duplicates: SQLite.Duplicates,
        order: some SQL.Query.Expression,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSON.Representation<[QueryValue]>> {
        SQL.Query.Aggregate(
            "json_group_array",
            distinct: duplicates.isDistinct,
            [json.queryFragment],
            order: order.queryFragment,
            filter: filter?.queryFragment
        )
    }

    @_disfavoredOverload
    @available(*, deprecated, message: "rewrite: json(group: $0 ? .removed : .kept, order: $1, filter: $2)")
    public func jsonGroupArray(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSON.Representation<[QueryValue]>> {
        self.json(group: isDistinct ? .removed : .kept, order: order, filter: filter)
    }
}

extension SQL.Definition where QueryValue: Codable {
    @_disfavoredOverload
    public func jsonb(
        group duplicates: SQLite.Duplicates,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSONB.Representation<[QueryValue]>> {
        SQL.Query.Aggregate(
            "jsonb_group_array",
            distinct: duplicates.isDistinct,
            [jsonb.queryFragment],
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

    @_disfavoredOverload
    public func jsonb(
        group duplicates: SQLite.Duplicates,
        order: some SQL.Query.Expression,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSONB.Representation<[QueryValue]>> {
        SQL.Query.Aggregate(
            "jsonb_group_array",
            distinct: duplicates.isDistinct,
            [jsonb.queryFragment],
            order: order.queryFragment,
            filter: filter?.queryFragment
        )
    }

    @_disfavoredOverload
    @available(*, deprecated, message: "rewrite: jsonb(group: $0 ? .removed : .kept, order: $1, filter: $2)")
    public func jsonbGroupArray(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONB.Representation<[QueryValue]>> {
        self.jsonb(group: isDistinct ? .removed : .kept, order: order, filter: filter)
    }
}

extension SQL.Definition where QueryValue: SQL::_OptionalProtocol & Codable {
    public func json<Wrapped: Codable>(
        group duplicates: SQLite.Duplicates,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSON.Representation<[Wrapped]>>
    where QueryValue == Wrapped? {
        let rowFilter = rowid.isNot(nil)
        let filterQueryFragment =
            if let filter {
                rowFilter.and(filter).queryFragment
            } else {
                rowFilter.queryFragment
            }
        return _jsonGroupArray(isDistinct: duplicates.isDistinct, order: nil, filter: filterQueryFragment)
    }

    @available(*, deprecated, message: "rewrite: json(group: $0 ? .removed : .kept, filter: $1)")
    public func jsonGroupArray<Wrapped: Codable>(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSON.Representation<[Wrapped]>>
    where QueryValue == Wrapped? {
        self.json(group: isDistinct ? .removed : .kept, filter: filter)
    }

    public func json<Wrapped: Codable>(
        group duplicates: SQLite.Duplicates,
        order: some SQL.Query.Expression,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSON.Representation<[Wrapped]>>
    where QueryValue == Wrapped? {
        let rowFilter = rowid.isNot(nil)
        let filterQueryFragment =
            if let filter {
                rowFilter.and(filter).queryFragment
            } else {
                rowFilter.queryFragment
            }
        return _jsonGroupArray(
            isDistinct: duplicates.isDistinct,
            order: order.queryFragment,
            filter: filterQueryFragment
        )
    }

    @available(*, deprecated, message: "rewrite: json(group: $0 ? .removed : .kept, order: $1, filter: $2)")
    public func jsonGroupArray<Wrapped: Codable>(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSON.Representation<[Wrapped]>>
    where QueryValue == Wrapped? {
        self.json(group: isDistinct ? .removed : .kept, order: order, filter: filter)
    }

    fileprivate func _jsonGroupArray<Wrapped: Codable>(
        isDistinct: Bool,
        order: ISO.`9075`.Fragment?,
        filter: ISO.`9075`.Fragment?
    ) -> SQL.Query.Aggregate<SQLite.JSON.Representation<[Wrapped]>>
    where QueryValue == Wrapped? {
        SQL.Query.Aggregate(
            "json_group_array",
            distinct: isDistinct,
            [QueryValue.columns.json.queryFragment],
            order: order,
            filter: filter
        )
    }
}

extension SQL.Definition where QueryValue: SQL::_OptionalProtocol & Codable {
    public func jsonb<Wrapped: Codable>(
        group duplicates: SQLite.Duplicates,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSONB.Representation<[Wrapped]>>
    where QueryValue == Wrapped? {
        let rowFilter = rowid.isNot(nil)
        let filterQueryFragment =
            if let filter {
                rowFilter.and(filter).queryFragment
            } else {
                rowFilter.queryFragment
            }
        return _jsonbGroupArray(isDistinct: duplicates.isDistinct, order: nil, filter: filterQueryFragment)
    }

    @available(*, deprecated, message: "rewrite: jsonb(group: $0 ? .removed : .kept, filter: $1)")
    public func jsonbGroupArray<Wrapped: Codable>(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONB.Representation<[Wrapped]>>
    where QueryValue == Wrapped? {
        self.jsonb(group: isDistinct ? .removed : .kept, filter: filter)
    }

    public func jsonb<Wrapped: Codable>(
        group duplicates: SQLite.Duplicates,
        order: some SQL.Query.Expression,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSONB.Representation<[Wrapped]>>
    where QueryValue == Wrapped? {
        let rowFilter = rowid.isNot(nil)
        let filterQueryFragment =
            if let filter {
                rowFilter.and(filter).queryFragment
            } else {
                rowFilter.queryFragment
            }
        return _jsonbGroupArray(
            isDistinct: duplicates.isDistinct,
            order: order.queryFragment,
            filter: filterQueryFragment
        )
    }

    @available(*, deprecated, message: "rewrite: jsonb(group: $0 ? .removed : .kept, order: $1, filter: $2)")
    public func jsonbGroupArray<Wrapped: Codable>(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONB.Representation<[Wrapped]>>
    where QueryValue == Wrapped? {
        self.jsonb(group: isDistinct ? .removed : .kept, order: order, filter: filter)
    }

    fileprivate func _jsonbGroupArray<Wrapped: Codable>(
        isDistinct: Bool,
        order: ISO.`9075`.Fragment?,
        filter: ISO.`9075`.Fragment?
    ) -> SQL.Query.Aggregate<SQLite.JSONB.Representation<[Wrapped]>>
    where QueryValue == Wrapped? {
        SQL.Query.Aggregate(
            "jsonb_group_array",
            distinct: isDistinct,
            [QueryValue.columns.jsonb.queryFragment],
            order: order,
            filter: filter
        )
    }
}

extension SQL.Definition where QueryValue: Codable {
    /// The row as a JSON object (`json_object`), one member per column.
    public var json: some SQL.Query.Expression<SQLite.JSON.Representation<QueryValue>> {
        SQL.Query.Function("json_object", SQL.Expression(_jsonObjectArguments))
    }

    @available(*, deprecated, renamed: "json")
    public func jsonObject() -> some SQL.QueryExpression<SQLite.JSON.Representation<QueryValue>> {
        json
    }

    fileprivate var _jsonObjectArguments: ISO.`9075`.Fragment {
        $_isSelecting.withValue(false) {
            Self.all
                .map { "\(text: $0.name), \($0.jsonEncoding($0.queryFragment))" as ISO.`9075`.Fragment }
                .joined(separator: ", ")
        }
    }
}

extension SQL.Definition where QueryValue: Codable {
    /// The row as a JSONB object (`jsonb_object`), one member per column.
    public var jsonb: some SQL.Query.Expression<SQLite.JSONB.Representation<QueryValue>> {
        SQL.Query.Function("jsonb_object", SQL.Expression(_jsonObjectArguments))
    }

    @available(*, deprecated, renamed: "jsonb")
    public func jsonbObject() -> some SQL.QueryExpression<SQLite.JSONB.Representation<QueryValue>> {
        jsonb
    }
}
