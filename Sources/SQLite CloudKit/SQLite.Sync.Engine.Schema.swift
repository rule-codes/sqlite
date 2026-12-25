#if SQL && CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            public enum Schema {}
        }
    #endif
#endif
