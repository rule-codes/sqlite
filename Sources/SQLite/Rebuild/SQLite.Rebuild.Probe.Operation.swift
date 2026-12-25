#if SQL
    internal import SQLite_SQL

    extension SQLite.Rebuild.Probe {
        enum Operation: Hashable, Sendable {
            case select
            case insert
            case update
            case delete
        }
    }
#endif
