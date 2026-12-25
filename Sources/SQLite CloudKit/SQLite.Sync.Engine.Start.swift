#if SQL && CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            @frozen public enum Start: Sendable, Hashable {
                case now
                case later
            }
        }
    #endif
#endif
