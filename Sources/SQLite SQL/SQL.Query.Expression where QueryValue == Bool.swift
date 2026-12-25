#if SQL
    public import SQL

    extension SQL.Query.Expression where QueryValue == Bool {
        public func likelihood(
            _ probability: Double
        ) -> some SQL.Query.Expression<QueryValue> {
            SQL.Query.Function<QueryValue>("likelihood", self, SQL.Expression<Double>("\(raw: probability)"))
        }

        public func likely() -> some SQL.Query.Expression<QueryValue> {
            SQL.Query.Function<QueryValue>("likely", self)
        }

        public func unlikely() -> some SQL.Query.Expression<QueryValue> {
            SQL.Query.Function<QueryValue>("unlikely", self)
        }
    }
#endif
