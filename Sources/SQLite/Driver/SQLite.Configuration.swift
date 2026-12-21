public import Cardinal
public import ISO_9075_Call_Level_Interface
public import SQL
public import SQLite_SQL

extension SQLite {
    // UNFROZEN: more of SQLite's connection settings can be added.
    public struct Configuration: Sendable {
        public var readonly = false

        public var foreignKeysEnabled = true

        public var busyTimeout: Duration?

        public var readers: Cardinal = 5

        public var checkpoint: Checkpoint?

        public var mapping: Cardinal?

        public var cache: Cache?

        public var trace: (@Sendable (String) -> Void)?

        public var observer: (@Sendable (SQL.Observation) -> Void)?

        var observers: SQL.Observation.Observers?

        var preparations: [@Sendable (borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> Void] = []

        public init() {}
    }
}

extension SQLite.Configuration {
    public mutating func prepare(
        _ body: @escaping @Sendable (borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> Void
    ) {
        preparations.append(body)
    }
}
