#if SQL
    internal import SQLite_SQL

    extension SQLite.Connection.Slot {
        enum Journal {
            case writeAheadLog
            case asFound
        }
    }
#endif
