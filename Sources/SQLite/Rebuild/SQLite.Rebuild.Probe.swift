#if SQL
    internal import SQLite_SQL

    extension SQLite.Rebuild {
        struct Probe: Hashable, Sendable {
            let name: String

            let operation: Operation
        }
    }
#endif
