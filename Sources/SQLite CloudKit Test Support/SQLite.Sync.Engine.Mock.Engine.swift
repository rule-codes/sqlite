#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import SQLite_CloudKit
        import OrderedCollections
        package import Synchronization
        package import SQLite_SQL

        extension SQLite.Sync.Engine.Mock {
            package final class Engine: SyncEngineProtocol {
                package let database: SQLite.Sync.Engine.Mock.Database
                package let parent: SQLite.Sync.Engine
                package let state: SQLite.Sync.Engine.Mock.Engine.State
                package let _fetchChangesScopes = Mutex<[CKSyncEngine.FetchChangesOptions.Scope]>([])
                package let _acceptedShareMetadata = Mutex<Set<ShareMetadata>>([])

                package init(
                    database: SQLite.Sync.Engine.Mock.Database,
                    parent: SQLite.Sync.Engine,
                    state: SQLite.Sync.Engine.Mock.Engine.State
                ) {
                    self.database = database
                    self.parent = parent
                    self.state = state
                }
            }
        }

        extension SQLite.Sync.Engine.Mock.Engine {

            package var scope: CKDatabase.Scope {
                database.databaseScope
            }

            package func accept(_ metadata: ShareMetadata) {
                _ = _acceptedShareMetadata.withLock { $0.insert(metadata) }
            }

            package func fetchChanges(_ options: CKSyncEngine.FetchChangesOptions) async throws {
                let modifications: [CKRecord]
                let zoneIDs: [CKRecordZone.ID]
                switch options.scope {
                case .all:
                    zoneIDs = database.state.withLock { Array($0.storage.keys) }

                case .allExcluding(let excludedZoneIDs):
                    zoneIDs = database.state.withLock {
                        Array(Set($0.storage.keys).subtracting(excludedZoneIDs))
                    }

                case .zoneIDs(let includedZoneIDs):
                    zoneIDs = includedZoneIDs

                @unknown default:
                    // swift-linter:disable:next fatal error outside tests
                    // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                    fatalError("The mock sync engine knows no other zone selection.")
                }

                modifications = database.state.withLock { state in
                    zoneIDs.reduce(into: [CKRecord]()) {
                        accum,
                        zoneID in
                        accum += ((state.storage[zoneID]?.records.values).map { Array($0) } ?? [])
                            .map {
                                guard let copy = $0.copy() as? CKRecord
                                // swift-linter:disable:next fatal error outside tests
                                // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                                else { fatalError("Could not copy CKRecord.") }
                                return copy
                            }
                            .filter {
                                guard let recordChangeTag = $0._recordChangeTag
                                else {
                                    preconditionFailure(
                                        "Records stored in database should have their 'recordChangeTag' assigned."
                                    )
                                }
                                return recordChangeTag > self.state.changeTag.withLock { $0 }
                            }
                    }
                }

                let lastChangeTag = self.state.changeTag.withLock { $0 }
                let deleted = database.state.withLock { state in
                    state.deletedRecords.filter { recordID, _, changeTag in
                        zoneIDs.contains(recordID.zoneID) && changeTag > lastChangeTag
                            && (state.storage[recordID.zoneID]?.records[recordID]?._recordChangeTag ?? 0) < changeTag
                    }
                }
                let deletions = deleted.map { ($0.0, $0.1) }

                guard !modifications.isEmpty || !deletions.isEmpty
                else { return }

                state.changeTag.withLock { changeTag in
                    changeTag = (modifications.compactMap(\._recordChangeTag) + deleted.map(\.changeTag)).max() ?? changeTag
                }

                await parent.handleEvent(
                    .fetchedRecordZoneChanges(modifications: modifications, deletions: deletions),
                    syncEngine: self
                )
            }

            package func sendChanges(_ options: CKSyncEngine.SendChangesOptions) async throws {

                if !parent.mock(for: database.databaseScope).state.pendingDatabaseChanges
                    .isEmpty
                {

                    try await parent.process(databaseChangesIn: database.databaseScope)
                }
                var pending = state.pendingRecordZoneChanges
                var batches = 0
                while !pending.isEmpty, batches < 10_000 {
                    batches += 1
                    try await parent.process(zoneChangesIn: database.databaseScope)
                    let next = state.pendingRecordZoneChanges
                    guard pending.count > 199, next != pending else { break }
                    pending = next
                }
            }

            package func recordZoneChangeBatch(
                pendingChanges: [CKSyncEngine.PendingRecordZoneChange],
                recordProvider: @Sendable (CKRecord.ID) async -> CKRecord?
            ) async -> CKSyncEngine.RecordZoneChangeBatch? {
                var recordsToSave: [CKRecord] = []
                var recordIDsSkipped: [CKRecord.ID] = []
                var recordIDsToDelete: [CKRecord.ID] = []
                for pendingChange in pendingChanges.prefix(199) {
                    switch pendingChange {
                    case .saveRecord(let recordID):
                        guard let record = await recordProvider(recordID)
                        else {
                            recordIDsSkipped.append(recordID)
                            continue
                        }
                        recordsToSave.append(record)

                    case .deleteRecord(let recordID):
                        recordIDsToDelete.append(recordID)

                    @unknown default:
                        // swift-linter:disable:next fatal error outside tests
                        // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                        fatalError("The mock sync engine knows no other pending change.")
                    }
                }

                state.remove(pendingRecordZoneChanges: recordsToSave.map { .saveRecord($0.recordID) })

                return CKSyncEngine.RecordZoneChangeBatch(
                    recordsToSave: recordsToSave,
                    recordIDsToDelete: recordIDsToDelete
                )
            }

            package func cancelOperations() async {
            }
        }
    #endif
#endif
