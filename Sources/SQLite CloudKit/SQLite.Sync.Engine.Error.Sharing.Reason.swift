#if CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine.Error.Sharing {
            @frozen public enum Reason: Sendable {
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
