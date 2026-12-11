#if CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Migration {
            @frozen public enum Uniqueness: Sendable {
                case kept
                case dropped
            }
        }
    #endif

#endif
