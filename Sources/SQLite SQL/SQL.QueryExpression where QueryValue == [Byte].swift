public import Byte
public import SQL

extension SQL.QueryExpression where QueryValue == [Byte] {
    public func hex() -> some SQL.QueryExpression<String> {
        SQL.QueryFunction<String>("hex", self)
    }
}
