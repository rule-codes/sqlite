public import ISO_9075_Foundation
public import SQL

extension SQLite.JSON.Each {
    public struct Selection: SQL.Selection {
        public let all: [ISO.`9075`.Fragment]

        public init(all: [ISO.`9075`.Fragment]) {
            self.all = all
        }
    }
}

extension SQLite.JSON.Each.Selection {
    public typealias QueryValue = SQLite.JSON.Each<Key, Value>
}
