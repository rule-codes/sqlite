public import Byte
public import SQL

extension SQL.QueryExpression where QueryValue == Bool {
    public func likelihood(
        _ probability: some SQL.QueryExpression<some FloatingPoint>
    ) -> some SQL.QueryExpression<QueryValue> {
        SQL.QueryFunction<QueryValue>("likelihood", self, probability)
    }

    public func likely() -> some SQL.QueryExpression<QueryValue> {
        SQL.QueryFunction<QueryValue>("likely", self)
    }

    public func unlikely() -> some SQL.QueryExpression<QueryValue> {
        SQL.QueryFunction<QueryValue>("unlikely", self)
    }
}

extension SQL.QueryExpression where QueryValue: BinaryInteger {
    public func randomblob() -> some SQL.QueryExpression<[Byte]> {
        SQL.QueryFunction<[Byte]>("randomblob", self)
    }

    public func zeroblob() -> some SQL.QueryExpression<[Byte]> {
        SQL.QueryFunction<[Byte]>("zeroblob", self)
    }
}

extension SQL.QueryExpression where QueryValue: _OptionalPromotable<String?> {
    public func unicode() -> some SQL.QueryExpression<Int?> {
        SQL.QueryFunction<Int?>("unicode", self)
    }
}

extension SQL.QueryExpression
where QueryValue: _OptionalPromotable, QueryValue._Optionalized.Wrapped: Numeric {
    public func sign() -> some SQL.QueryExpression<QueryValue> {
        SQL.QueryFunction<QueryValue>("sign", self)
    }
}

extension SQL.QueryExpression where QueryValue: _OptionalPromotable<String?> {
    public func unhex(
        _ characters: (some SQL.QueryExpression<String>)? = String?.none
    ) -> some SQL.QueryExpression<[Byte]?> {
        guard let characters else {
            return SQL.QueryFunction<[Byte]?>("unhex", self)
        }
        return SQL.QueryFunction<[Byte]?>("unhex", self, characters)
    }
}
