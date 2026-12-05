public import ISO_9075_Foundation
public import SQL

extension SQLite.JSONB.Each {
    public struct Selection: SQL.Selection {
        public let all: [ISO.`9075`.Fragment]

        public init(all: [ISO.`9075`.Fragment]) {
            self.all = all
        }
    }
}

extension SQLite.JSONB.Each.Selection {
    public typealias QueryValue = SQLite.JSONB.Each<Key, Value>
}
