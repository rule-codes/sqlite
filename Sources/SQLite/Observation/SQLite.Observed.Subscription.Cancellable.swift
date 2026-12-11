#if Observation
    import SQLite_SQL
    import Synchronization

    extension SQLite.Observed.Subscription {
        internal final class Cancellable: Sendable {
            let task = Mutex<Task<Void, Never>?>(nil)

            internal init() {}
        }
    }
#endif
