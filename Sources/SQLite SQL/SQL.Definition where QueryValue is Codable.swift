#if SQL
    import ISO_9075_2
    public import SQL

    extension SQL.Definition where QueryValue: Codable {
        @_disfavoredOverload
        public func json(
            group duplicates: SQLite.Duplicates,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<SQLite.JSON.Representation<[QueryValue]>> {
            SQL.Query.Aggregate(
                "json_group_array",
                quantifier: duplicates.quantifier,
                [json.fragment],
                filter: filter?.fragment
            )
        }

        @_disfavoredOverload
        public func json(
            group duplicates: SQLite.Duplicates,
            order: some SQL.Query.Expression,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<SQLite.JSON.Representation<[QueryValue]>> {
            SQL.Query.Aggregate(
                "json_group_array",
                quantifier: duplicates.quantifier,
                [json.fragment],
                order: order.fragment,
                filter: filter?.fragment
            )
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
                quantifier: duplicates.quantifier,
                [jsonb.fragment],
                filter: filter?.fragment
            )
        }

        @_disfavoredOverload
        public func jsonb(
            group duplicates: SQLite.Duplicates,
            order: some SQL.Query.Expression,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<SQLite.JSONB.Representation<[QueryValue]>> {
            SQL.Query.Aggregate(
                "jsonb_group_array",
                quantifier: duplicates.quantifier,
                [jsonb.fragment],
                order: order.fragment,
                filter: filter?.fragment
            )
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
                    rowFilter.and(filter).fragment
                } else {
                    rowFilter.fragment
                }
            return _jsonGroupArray(quantifier: duplicates.quantifier, order: nil, filter: filterQueryFragment)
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
                    rowFilter.and(filter).fragment
                } else {
                    rowFilter.fragment
                }
            return _jsonGroupArray(
                quantifier: duplicates.quantifier,
                order: order.fragment,
                filter: filterQueryFragment
            )
        }

        fileprivate func _jsonGroupArray<Wrapped: Codable>(
            quantifier: SQL.Quantifier,
            order: ISO.`9075`.`2`.Fragment?,
            filter: ISO.`9075`.`2`.Fragment?
        ) -> SQL.Query.Aggregate<SQLite.JSON.Representation<[Wrapped]>>
        where QueryValue == Wrapped? {
            SQL.Query.Aggregate(
                "json_group_array",
                quantifier: quantifier,
                [QueryValue.columns.json.fragment],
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
                    rowFilter.and(filter).fragment
                } else {
                    rowFilter.fragment
                }
            return _jsonbGroupArray(quantifier: duplicates.quantifier, order: nil, filter: filterQueryFragment)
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
                    rowFilter.and(filter).fragment
                } else {
                    rowFilter.fragment
                }
            return _jsonbGroupArray(
                quantifier: duplicates.quantifier,
                order: order.fragment,
                filter: filterQueryFragment
            )
        }

        fileprivate func _jsonbGroupArray<Wrapped: Codable>(
            quantifier: SQL.Quantifier,
            order: ISO.`9075`.`2`.Fragment?,
            filter: ISO.`9075`.`2`.Fragment?
        ) -> SQL.Query.Aggregate<SQLite.JSONB.Representation<[Wrapped]>>
        where QueryValue == Wrapped? {
            SQL.Query.Aggregate(
                "jsonb_group_array",
                quantifier: quantifier,
                [QueryValue.columns.jsonb.fragment],
                order: order,
                filter: filter
            )
        }
    }

    extension SQL.Definition where QueryValue: Codable {
        public var json: some SQL.Query.Expression<SQLite.JSON.Representation<QueryValue>> {
            SQL.Query.Function("json_object", SQL.Expression(_jsonObjectArguments))
        }

        fileprivate var _jsonObjectArguments: ISO.`9075`.`2`.Fragment {
            $_isSelecting.withValue(false) {
                var arguments: ISO.`9075`.`2`.Fragment = ""
                for (position, column) in Self.all.enumerated() {
                    if position > 0 { arguments.append(", ") }
                    arguments.append("\(text: column.name), \(column.jsonEncoding(column.fragment))")
                }
                return arguments
            }
        }
    }

    extension SQL.Definition where QueryValue: Codable {
        public var jsonb: some SQL.Query.Expression<SQLite.JSONB.Representation<QueryValue>> {
            SQL.Query.Function("jsonb_object", SQL.Expression(_jsonObjectArguments))
        }
    }
#endif
