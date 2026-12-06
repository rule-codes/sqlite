#if CloudKit
    #if canImport(CloudKit)
        import CloudKit
        import SQLite_CloudKit
        import OrderedCollections
        import Synchronization
        import SQLite_SQL

        extension SQLite.Sync.Engine {
            package struct SendRecordsCallback {
                let operation: @Sendable () async -> Void
            }
        }

        extension SQLite.Sync.Engine.SendRecordsCallback {
            package func receive() async {
                await operation()
            }
        }
    #endif
#endif
