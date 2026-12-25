#if SQL
    public import SQL

    extension SQL.Query.Expression
    where QueryValue: _OptionalPromotable, QueryValue._Optionalized.Wrapped: Numeric {
        public func total(
            duplicates: SQLite.Duplicates = .kept,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<Double> {
            SQL.Query.Aggregate<Double>(
                "total",
                quantifier: duplicates.quantifier,
                [fragment],
                filter: filter?.fragment
            )
        }
    }

    extension SQL.Query.Expression
    where QueryValue: _OptionalPromotable, QueryValue._Optionalized.Wrapped: Numeric {
        public func sign() -> some SQL.Query.Expression<QueryValue> {
            SQL.Query.Function<QueryValue>("sign", self)
        }
    }
#endif
