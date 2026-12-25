#if SQL && CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            public final class Reset: Delegate {
                public init() {}
            }
        }
    #endif
#endif
