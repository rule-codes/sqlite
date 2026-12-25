#if SQL && CloudKit
    #if canImport(CloudKit)
        package import CloudKit

        package protocol CKSyncEngineStateProtocol: Sendable {
            var pendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange] { get }
            var pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange] { get }
            func add(pendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange])
            func remove(pendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange])
            func add(pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange])
            func remove(pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange])
        }
    #endif
#endif
