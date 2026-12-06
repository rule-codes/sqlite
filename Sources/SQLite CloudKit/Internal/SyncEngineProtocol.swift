#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit

        package protocol SyncEngineProtocol<Database, State>: AnyObject, Sendable {
            associatedtype State: CKSyncEngineStateProtocol
            associatedtype Database: CloudDatabase

            var database: Database { get }
            var state: State { get }

            // swift-linter:disable:next compound identifier
            // REASON: the name of CKSyncEngine's own member, which this requirement mirrors.
            func cancelOperations() async
            // swift-linter:disable:next compound identifier
            // REASON: the name of CKSyncEngine's own member, which this requirement mirrors.
            // swift-linter:disable:next untyped throws
            // REASON: CKSyncEngine witnesses this requirement with its own method, which throws CloudKit's errors untyped.
            func fetchChanges(_ options: CKSyncEngine.FetchChangesOptions) async throws
            // swift-linter:disable:next compound identifier
            // REASON: the name of CKSyncEngine.RecordZoneChangeBatch, whose initializer this requirement mirrors.
            func recordZoneChangeBatch(
                pendingChanges: [CKSyncEngine.PendingRecordZoneChange],
                recordProvider: @Sendable (CKRecord.ID) async -> CKRecord?
            ) async -> CKSyncEngine.RecordZoneChangeBatch?
            // swift-linter:disable:next compound identifier
            // REASON: the name of CKSyncEngine's own member, which this requirement mirrors.
            // swift-linter:disable:next untyped throws
            // REASON: CKSyncEngine witnesses this requirement with its own method, which throws CloudKit's errors untyped.
            func sendChanges(_ options: CKSyncEngine.SendChangesOptions) async throws
        }
    #endif

#endif
