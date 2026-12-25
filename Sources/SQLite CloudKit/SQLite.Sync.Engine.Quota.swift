#if SQL && CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            @frozen public enum Quota: Sendable, Hashable {
                case exceeded
                case restored
            }
        }
    #endif
#endif
