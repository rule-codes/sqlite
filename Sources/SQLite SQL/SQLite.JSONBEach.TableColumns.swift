public import ISO_9075_Foundation
public import SQL

extension SQLite.JSONBEach {
    public struct TableColumns: SQL.TableDefinition, Sendable {}
}

extension SQLite.JSONBEach.TableColumns {
    public typealias QueryValue = SQLite.JSONBEach<Key, Value>

    public static var allColumns: [SQL.Column<QueryValue>] {
        Self().key._columns + Self().value._columns
    }

    public static var writableColumns: [SQL.Column<QueryValue>] { [] }

    public var key: SQL.GeneratedColumn<QueryValue, Key> {
        SQL.GeneratedColumn("key", keyPath: \QueryValue.key)
    }

    public var value: SQL.GeneratedColumn<QueryValue, Value> {
        SQL.GeneratedColumn("value", keyPath: \QueryValue.value)
    }
}
