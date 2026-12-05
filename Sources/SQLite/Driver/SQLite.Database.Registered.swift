internal import ISO_9075_Call_Level_Interface
internal import SQL
internal import SQLite_SQL

extension SQLite.Database {
    /// A followed read that is registered, and the answer it had then. Made on the writer, so that no commit falls
    /// between the answer and the registration.
    struct Registered<Value: Sendable>: Sendable {
        let first: Value
        let subscription: SQLite.Subscription<Value>

        init(
            hub: SQLite.Hub,
            listener: some Actor,
            same: (@Sendable (Value, Value) -> Bool)?,
            body: @escaping @Sendable (borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> Value,
            on connection: borrowing SQLite.Connection
        ) throws(ISO.`9075`.Error) {
            let (first, region) = try connection.measure(body)
            self.first = first
            self.subscription = SQLite.Subscription(
                isolation: listener,
                first: first,
                region: region,
                yieldsFirst: false,
                same: same,
                body: body
            )
            hub.add(subscription)
        }
    }
}
