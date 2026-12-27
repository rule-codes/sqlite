#if SQL
    internal import SQLite_SQL
    internal import Synchronization

    extension SQLite.Readers {
        final class Reader: Sendable {
            let worker: SQLite.Worker

            let load = Atomic<Int>(1)

            init(worker: SQLite.Worker) { self.worker = worker }
        }
    }
#endif
