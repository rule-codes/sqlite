#if SQL
    internal import SQLite_SQL
    internal import SQLite_Shims
    internal import Synchronization

    extension SQLite.Readers {
        struct State {
            var workers: [SQLite.Worker] = []
            var load: [Int] = []
            var closed = false
        }
    }
#endif
