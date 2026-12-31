#if SQL
    public import ISO_9075_2
    public import SQL

    extension SQLite.JSONB.Each {
        @frozen public struct Selection: SQL.Selection {
            public let all: [ISO.`9075`.`2`.Fragment]
        }
    }

    extension SQLite.JSONB.Each.Selection {
        public typealias QueryValue = SQLite.JSONB.Each<Key, Value>
    }

    extension SQLite.JSONB.Each.Selection: Swift.Equatable where Key: Swift.Equatable, Value: Swift.Equatable {}
    extension SQLite.JSONB.Each.Selection: Swift.Hashable where Key: Swift.Hashable, Value: Swift.Hashable {}
#endif
