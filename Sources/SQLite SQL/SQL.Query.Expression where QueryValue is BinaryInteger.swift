#if SQL
    public import Byte
    public import SQL

    extension SQL.Query.Expression where QueryValue: BinaryInteger {
        public func randomblob() -> some SQL.Query.Expression<[Byte]> {
            SQL.Query.Function<[Byte]>("randomblob", self)
        }

        public func zeroblob() -> some SQL.Query.Expression<[Byte]> {
            SQL.Query.Function<[Byte]>("zeroblob", self)
        }
    }
#endif
