#if SQL
    public import SQLite_SQL

    extension SQLite.Connection {
        @frozen public enum Completion: Sendable {
            case commit
            case rollback
        }
    }
#endif
