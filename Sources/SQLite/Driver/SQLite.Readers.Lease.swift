#if SQL
    internal import SQLite_SQL
    internal import SQLite_Shims
    internal import Synchronization

    extension SQLite.Readers {

        struct Lease {
            let worker: SQLite.Worker
            let index: Int
        }
    }
#endif
