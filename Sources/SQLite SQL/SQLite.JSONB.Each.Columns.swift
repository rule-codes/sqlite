import ISO_9075_Foundation
public import SQL

extension SQLite.JSONB.Each {
    /// The columns of the table-valued function: its key and its value.
    public struct Columns: SQL.Definition, Sendable {}

    public typealias TableColumns = Columns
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
