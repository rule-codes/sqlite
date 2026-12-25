#if SQL
    internal import ISO_9075_3
    internal import SQLite_SQL
    internal import Synchronization

    extension SQLite.Subscription {
        struct State {
            var last: Value?
            var region: SQLite.Region
            var latest: (number: Int, element: Element)?
            var taken = 0
            var waiter: CheckedContinuation<Delivery?, Never>?
            var transit = false
            var acknowledgements: [(need: Int, continuation: CheckedContinuation<Void, Never>)] = []
            var gone = false
            var pulled = false
            var refreshed = false
            var task: UInt = 0
        }
    }
#endif
