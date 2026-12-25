#if SQL
    public import Byte
    public import SQL

    extension SQL.Query.Expression where QueryValue == [Byte] {
        public func hex() -> some SQL.Query.Expression<String> {
            SQL.Query.Function<String>("hex", self)
        }
    }
#endif
