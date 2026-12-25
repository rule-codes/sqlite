#if SQL
    internal import ISO_9075_3
    internal import SQL
    internal import SQLite_SQL

    extension SQLite.Database {
        struct Registered<Value: Sendable>: Sendable {
            let first: Value
            let subscription: SQLite.Subscription<Value>

            init(
                hub: SQLite.Hub,
                listener: some Actor,
                same: (@Sendable (Value, Value) -> Bool)?,
                body: @escaping @Sendable (borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Value,
                on connection: borrowing SQLite.Connection
            ) throws(ISO.`9075`.`3`.Error) {
                let (first, region) = try connection.measure(body)
                self.first = first
                self.subscription = SQLite.Subscription(
                    isolation: listener,
                    first: first,
                    region: region,
                    yieldsFirst: false,
                    pulled: true,
                    same: same,
                    body: body
                )
                hub.add(subscription)
            }
        }
    }
#endif
