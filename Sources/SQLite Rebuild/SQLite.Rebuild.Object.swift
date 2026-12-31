#if SQL
    public import SQLite_SQL

    extension SQLite.Rebuild {
        @frozen public enum Object: String, Hashable {
            case table
            case index
            case trigger
            case view
        }
    }
#endif
