#if SQL && CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        import SQLite_CloudKit
        import SQLite_SQL

        extension SQLite.Sync.Engine.Mock.Engine.State {
            package struct Pending {
                package var changeTag = 0
                var recordZoneChanges = Queue<CKSyncEngine.PendingRecordZoneChange>()
                var databaseChanges = Queue<CKSyncEngine.PendingDatabaseChange>()
            }
        }
    #endif
#endif
