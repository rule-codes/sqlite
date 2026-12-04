import ISO_9075_Foundation
public import SQL

extension SQLite.JSONB.Each {
    public struct TableColumns: SQL.TableDefinition, Sendable {}
}

extension SQLite.JSONB.Each.TableColumns {
    public typealias QueryValue = SQLite.JSONB.Each<Key, Value>

    // swift-linter:disable:next compound identifier
    // REASON: witness of SQL.TableDefinition.allColumns, a requirement the sql package names.
    public static var allColumns: [SQL.Column<QueryValue>] {
        Self().key._columns + Self().value._columns
    }

    // swift-linter:disable:next compound identifier
    // REASON: witness of SQL.TableDefinition.writableColumns, a requirement the sql package names.
    public static var writableColumns: [SQL.Column<QueryValue>] { [] }

    public var key: SQL.GeneratedColumn<QueryValue, Key> {
        SQL.GeneratedColumn("key", keyPath: \QueryValue.key)
    }

    public var value: SQL.GeneratedColumn<QueryValue, Value> {
        SQL.GeneratedColumn("value", keyPath: \QueryValue.value)
    }
}
