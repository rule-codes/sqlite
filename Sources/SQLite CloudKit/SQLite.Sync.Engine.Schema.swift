#if CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            /// What a schema needs to be synchronized, and why it cannot be.
            public enum Schema {}
        }
    #endif
#endif
