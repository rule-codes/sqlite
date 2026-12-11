internal import ISO_9075_Call_Level_Interface
internal import SQL
internal import SQLite_SQL

extension SQLite.Observation {
    @usableFromInline
    final class Token {
        let lease: Lease

        init(_ subscription: SQLite.Subscription<Value>, hub: SQLite.Hub) {
            self.lease = Lease(subscription, hub: hub)
        }
    }
}

extension SQLite.Observation.Token {
    var subscription: SQLite.Subscription<Value> { lease.subscription }
}
