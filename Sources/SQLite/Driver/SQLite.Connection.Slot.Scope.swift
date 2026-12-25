#if SQL
    internal import SQLite_SQL

    extension SQLite.Connection.Slot {
        enum Scope {
            case read
            case guardedRead
            case write
            case rollback
            case bare
            case schema
        }
    }
#endif
