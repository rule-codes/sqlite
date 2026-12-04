public import ISO_9075_Foundation
public import SQL

extension SQLite.JSON.Each {
    public struct Selection: SQL.TableExpression {
        public let allColumns: [ISO.`9075`.Fragment]

        public init(allColumns: [ISO.`9075`.Fragment]) {
            self.allColumns = allColumns
        }
    }
}

extension SQLite.JSON.Each.Selection {
    public typealias QueryValue = SQLite.JSON.Each<Key, Value>
}
