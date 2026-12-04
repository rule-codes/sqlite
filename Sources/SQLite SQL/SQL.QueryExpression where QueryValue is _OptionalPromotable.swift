public import Byte
public import SQL

extension SQL.QueryExpression where QueryValue: _OptionalPromotable<String?> {
    public func quote() -> some SQL.QueryExpression<QueryValue> {
        SQL.QueryFunction<QueryValue>("quote", self)
    }
}

extension SQL.QueryExpression where QueryValue: _OptionalPromotable<String?> {
    public func unicode() -> some SQL.QueryExpression<Int?> {
        SQL.QueryFunction<Int?>("unicode", self)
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
