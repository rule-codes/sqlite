#if SQL
    public import SQL

    extension SQL.Query.Expression
    where QueryValue: _OptionalPromotable, QueryValue._Optionalized.Wrapped == String {
        public func joined(
            separator: (some SQL.Query.Expression)? = String?.none,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<String?> {
            SQL.Query.Aggregate<String?>(
                "group_concat",
                separator.map { [fragment, $0.fragment] } ?? [fragment],
                filter: filter?.fragment
            )
        }

        public func joined(
            separator: (some SQL.Query.Expression)? = String?.none,
            order: some SQL.Query.Expression,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<String?> {
            SQL.Query.Aggregate<String?>(
                "group_concat",
                separator.map { [fragment, $0.fragment] } ?? [fragment],
                order: order.fragment,
                filter: filter?.fragment
            )
        }

        public func joined(
            duplicates: SQLite.Duplicates,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<String?> {
            SQL.Query.Aggregate<String?>(
                "group_concat",
                quantifier: duplicates.quantifier,
                [fragment],
                filter: filter?.fragment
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
                [fragment],
                order: order.fragment,
                filter: filter?.fragment
            )
        }
    }
#endif
