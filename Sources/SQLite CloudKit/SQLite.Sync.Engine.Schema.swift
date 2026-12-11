#if CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            @frozen public enum Schema {}
        }
    #endif
#endif
