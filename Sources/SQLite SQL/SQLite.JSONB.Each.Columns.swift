#if SQL
    import ISO_9075_2
    public import SQL

    extension SQLite.JSONB.Each {
        @frozen public struct Columns: SQL.Definition {}

        public typealias Definition = Columns
    }

    extension SQLite.JSONB.Each.Columns {
        public typealias QueryValue = SQLite.JSONB.Each<Key, Value>

        public static var all: [SQL.Column<QueryValue>] {
            Self().key._columns + Self().value._columns
        }

        public static var writable: [SQL.Column<QueryValue>] { [] }

        public var key: SQL.Columns.Generated<QueryValue, Key> {
            SQL.Columns.Generated("key", keyPath: \QueryValue.key)
        }

        public var value: SQL.Columns.Generated<QueryValue, Value> {
            SQL.Columns.Generated("value", keyPath: \QueryValue.value)
        }
    }

    extension SQLite.JSONB.Each.Columns: Swift.Equatable where Key: Swift.Equatable, Value: Swift.Equatable {}
    extension SQLite.JSONB.Each.Columns: Swift.Hashable where Key: Swift.Hashable, Value: Swift.Hashable {}
#endif
