#if SQL
    public import SQLite_SQL

    extension SQLite.Configuration {
        @frozen public enum Cache: Sendable, Equatable {
            case pages(Int)
            case kibibytes(Int)
        }
    }
#endif
