public import ISO_9075_Foundation
public import SQL

extension SQLite.JSONBEach {
    public struct Selection: SQL.TableExpression {
        public let allColumns: [ISO.`9075`.Fragment]

        public init(allColumns: [ISO.`9075`.Fragment]) {
            self.allColumns = allColumns
        }
    }
}

extension SQLite.JSONBEach.Selection {
    public typealias QueryValue = SQLite.JSONBEach<Key, Value>
}
