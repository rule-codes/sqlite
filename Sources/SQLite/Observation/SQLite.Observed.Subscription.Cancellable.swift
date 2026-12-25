#if SQL && Observation
    import SQLite_SQL
    import Synchronization

    extension SQLite.Observed.Subscription {
        internal final class Cancellable: Sendable {
            // SAFETY: the task is set once it starts and cancelled from a synchronous cancel or deinit; no await inside.
            let task = Mutex<Task<Void, Never>?>(nil)

            internal init() {}
        }
    }
#endif
