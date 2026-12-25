#if SQL && CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine.Error.Sharing {
            // UNFROZEN: more sharing failures can be added.
            public enum Reason: Sendable {
                case shareCouldNotBeCreated
                case recordMetadataNotFound
                case recordNotRoot([String])
                case recordTableNotSynchronized
                case recordTablePrivate
                case shareNotFound
                case syncEngineNotRunning
            }
        }
    #endif
#endif
