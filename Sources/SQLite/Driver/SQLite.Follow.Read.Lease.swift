#if SQL
    internal import ISO_9075_3
    internal import SQL
    internal import SQLite_SQL

    extension SQLite.Follow.Read {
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
#endif
