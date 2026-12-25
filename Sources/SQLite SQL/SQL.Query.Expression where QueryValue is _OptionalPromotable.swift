#if SQL
    public import Byte
    public import SQL

    extension SQL.Query.Expression where QueryValue: _OptionalPromotable<String?> {
        public func quote() -> some SQL.Query.Expression<QueryValue> {
            SQL.Query.Function<QueryValue>("quote", self)
        }
    }

    extension SQL.Query.Expression where QueryValue: _OptionalPromotable<String?> {
        public func unicode() -> some SQL.Query.Expression<Int?> {
            SQL.Query.Function<Int?>("unicode", self)
        }
    }

    extension SQL.Query.Expression where QueryValue: _OptionalPromotable<String?> {
        public func unhex(
            _ characters: (some SQL.Query.Expression<String>)? = String?.none
        ) -> some SQL.Query.Expression<[Byte]?> {
            guard let characters else {
                return SQL.Query.Function<[Byte]?>("unhex", self)
            }
            return SQL.Query.Function<[Byte]?>("unhex", self, characters)
        }
    }
#endif
