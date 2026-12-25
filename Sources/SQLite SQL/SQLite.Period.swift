#if SQL
    extension SQLite {
        @frozen public enum Period: Sendable {
            case month

            case year
        }
    }
#endif
