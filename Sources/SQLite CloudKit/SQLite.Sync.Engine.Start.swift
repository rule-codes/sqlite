#if CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            /// When a new engine starts to synchronize.
            public enum Start: Sendable, Hashable {
                /// As soon as the engine is made.
                case now
                /// When ``SQLite/Sync/Engine/start()`` is called.
                case later
            }
        }
    #endif
#endif
