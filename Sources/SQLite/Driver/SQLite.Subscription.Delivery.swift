#if SQL
    internal import ISO_9075_3
    internal import SQLite_SQL
    internal import Synchronization

    extension SQLite.Subscription {
        struct Delivery: Sendable {
            let number: Int
            let element: Element
        }
    }
#endif
