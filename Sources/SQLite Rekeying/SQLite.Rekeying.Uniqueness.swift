#if SQL
    public import SQLite_SQL

    extension SQLite.Rekeying {
        @frozen public enum Uniqueness {
            case kept
            case dropped
        }
    }
#endif
