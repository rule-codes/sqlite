#if SQL
    internal import SQLite_SQL
    internal import SQLite_Shims
    internal import Synchronization

    extension SQLite.Readers {
        struct State {
            var readers: [Reader] = []
            var closed = false
        }
    }
#endif
