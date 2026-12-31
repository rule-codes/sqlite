#if SQL
    public import SQLite_SQL

    extension SQLite.Configuration {
        @frozen public enum Cache: Equatable {
            case pages(Int)
            case kibibytes(Int)
        }
    }

    extension SQLite.Configuration.Cache: Swift.Hashable {}
#endif
