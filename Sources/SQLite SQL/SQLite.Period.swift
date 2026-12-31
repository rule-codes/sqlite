#if SQL
    extension SQLite {
        @frozen public enum Period {
            case month

            case year
        }
    }
#endif
