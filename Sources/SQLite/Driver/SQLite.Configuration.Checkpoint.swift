#if SQL
    public import SQLite_SQL

    extension SQLite.Configuration {
        // UNFROZEN: more checkpoint strategies can be added.
        public enum Checkpoint: Sendable, Equatable {
            case automatic(pages: Int)

            case concurrent(pages: Int, limit: Int)
        }
    }

    extension SQLite.Configuration.Checkpoint: Swift.Hashable {}
#endif
