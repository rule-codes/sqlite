#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit

        package protocol CKSyncEngineStateProtocol: Sendable {
            // swift-linter:disable:next compound identifier
            // REASON: the name of CKSyncEngine.State's own member, which this requirement mirrors.
            var pendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange] { get }
            // swift-linter:disable:next compound identifier
            // REASON: the name of CKSyncEngine.State's own member, which this requirement mirrors.
            var pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange] { get }
            func add(pendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange])
            func remove(pendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange])
            func add(pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange])
            func remove(pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange])
        }
    #endif
#endif
