#if CloudKit
    #if canImport(CloudKit)
        public import SQLite

        extension SQLite.Sync.Engine {
            public enum Context: Sendable, Hashable {
                case live
                case preview
                case test
            }
        }
    #endif
#endif
