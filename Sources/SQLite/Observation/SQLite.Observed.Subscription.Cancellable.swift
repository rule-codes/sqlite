#if Observation
    public import SQLite_SQL
    import Synchronization

    extension SQLite.Observed.Subscription {
        @usableFromInline
        internal final class Cancellable: Sendable {
            let task = Mutex<Task<Void, Never>?>(nil)

            @usableFromInline
            internal init() {}
        }
    }
#endif
