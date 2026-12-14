#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        import SQLite_CloudKit
        import SQLite_SQL

        extension SQLite.Sync.Engine.Mock.Engine.State {
            package struct Pending {
                package var changeTag = 0
                var recordZoneChanges: [CKSyncEngine.PendingRecordZoneChange] = []
                var databaseChanges: [CKSyncEngine.PendingDatabaseChange] = []
            }
        }
    #endif
#endif
