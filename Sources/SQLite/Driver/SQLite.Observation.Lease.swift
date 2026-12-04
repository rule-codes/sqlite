internal import ISO_9075_Call_Level_Interface
internal import SQL
internal import SQLite_SQL

extension SQLite.Observation {
    /// The registration of one followed read: it ends when this is gone.
    final class Lease: Sendable {
        let subscription: SQLite.Subscription<Value>
        let hub: SQLite.Hub

        init(_ subscription: SQLite.Subscription<Value>, hub: SQLite.Hub) {
            self.subscription = subscription
            self.hub = hub
        }

        deinit {
            subscription.leave()
            hub.remove(subscription)
        }
    }
}
