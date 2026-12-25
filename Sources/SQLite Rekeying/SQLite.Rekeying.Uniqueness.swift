#if SQL
    public import SQLite_SQL

    extension SQLite.Rekeying {
        @frozen public enum Uniqueness: Sendable {
            case kept
            case dropped
        }
    }
#endif
