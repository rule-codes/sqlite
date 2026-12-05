import ISO_9075_Foundation
public import SQL

extension SQLite.JSONB.Each {
    public struct TableColumns: SQL.Definition, Sendable {}
}

extension SQLite.JSONB.Each.TableColumns {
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
