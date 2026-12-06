#if CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            public enum Context: Sendable {
                case live
                case preview
                case test
            }
        }
    #endif
#endif
