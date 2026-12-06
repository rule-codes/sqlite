#if CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Migration {
            /// Whether a migration keeps the uniqueness constraints of the columns it migrates.
            public enum Uniqueness: Sendable {
                case kept
                case dropped
            }
        }
    #endif

#endif
