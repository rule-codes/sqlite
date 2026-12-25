#if SQL
    extension SQLite {
        @frozen public enum Handling: Sendable {
            case rejected

            case ignored
        }
    }
#endif
