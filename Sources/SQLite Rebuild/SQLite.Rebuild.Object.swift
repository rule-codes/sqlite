#if SQL
    public import SQLite_SQL

    extension SQLite.Rebuild {
        @frozen public enum Object: String, Hashable, Sendable {
            case table
            case index
            case trigger
            case view
        }
    }
#endif
