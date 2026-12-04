public import Byte
public import SQL

extension SQL.QueryExpression where QueryValue: BinaryInteger {
    public func randomblob() -> some SQL.QueryExpression<[Byte]> {
        SQL.QueryFunction<[Byte]>("randomblob", self)
    }

    public func zeroblob() -> some SQL.QueryExpression<[Byte]> {
        SQL.QueryFunction<[Byte]>("zeroblob", self)
    }
}
