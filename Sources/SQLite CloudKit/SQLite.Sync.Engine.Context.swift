#if SQL && CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            public enum Context: Sendable, Hashable {
                case live
                case preview
                case test
            }
        }
    #endif
#endif
