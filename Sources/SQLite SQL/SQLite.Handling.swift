#if SQL
    extension SQLite {
        @frozen public enum Handling {
            case rejected

            case ignored
        }
    }
#endif
