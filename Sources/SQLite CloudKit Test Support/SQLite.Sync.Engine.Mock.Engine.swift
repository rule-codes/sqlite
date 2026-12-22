#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import SQLite_CloudKit
        package import Synchronization
        package import SQLite_SQL

        extension SQLite.Sync.Engine.Mock {
            package final class Engine: SyncEngineProtocol {
                package let database: SQLite.Sync.Engine.Mock.Database
                package let parent: SQLite.Sync.Engine
                package let state: SQLite.Sync.Engine.Mock.Engine.State
                package let sends = Atomic<Int>(0)
                // SAFETY: a test and the engine's resend task both send; a Mutex keeps the list whole, as an Atomic cannot.
                package let refusals = Mutex<[CKError.Code]>([])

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
            @TaskLocal private static var isDelivering = false

            package func deliver(_ event: SQLite.Sync.Engine.Event) async {
                await Self.$isDelivering.withValue(true) {
                    await parent.handleEvent(event, syncEngine: self)
                }
            }

            private func requireNoCallback() {
                precondition(
                    !Self.isDelivering,
                    "Cannot await a call into CKSyncEngine from within a delegate callback. Try a detached Task instead."
                )
            }

            package var scope: CKDatabase.Scope {
                database.databaseScope
            }

            package func fetchChanges(_ options: CKSyncEngine.FetchChangesOptions) async throws {
                requireNoCallback()
                let modifications: [CKRecord]
                let zoneIDs: [CKRecordZone.ID]
                switch options.scope {
                case .all:
                    zoneIDs = await database.access { Array($0.storage.keys) }

                case .allExcluding(let excludedZoneIDs):
                    zoneIDs = await database.access {
                        Array(Set($0.storage.keys).subtracting(excludedZoneIDs))
                    }

                case .zoneIDs(let includedZoneIDs):
                    zoneIDs = includedZoneIDs

                @unknown default:
                    // swift-linter:disable:next fatal error outside tests
                    // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                    fatalError("The mock sync engine knows no other zone selection.")
                }

                let lastChangeTag = self.state.pending.withLock { $0.changeTag }
                modifications = await database.access { state in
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
                                return recordChangeTag > lastChangeTag
                            }
                    }
                }

                let deleted = await database.access { state in
                    state.deletedRecords.filter { recordID, _, changeTag in
                        zoneIDs.contains(recordID.zoneID) && changeTag > lastChangeTag
                            && (state.storage[recordID.zoneID]?.records[recordID]?._recordChangeTag ?? 0) < changeTag
                    }
                }
                let deletions = deleted.map { ($0.0, $0.1) }

                guard !modifications.isEmpty || !deletions.isEmpty
                else { return }

                state.pending.withLock { pending in
                    pending.changeTag = (modifications.compactMap(\._recordChangeTag) + deleted.map(\.changeTag)).max() ?? pending.changeTag
                }

                await deliver(.fetchedRecordZoneChanges(modifications: modifications, deletions: deletions))
            }

            package func sendChanges(_ options: CKSyncEngine.SendChangesOptions) async throws {
                requireNoCallback()
                sends.add(1, ordering: .relaxed)
                await deliver(.willSendChanges)
                let sent = await SQLite.Sync.Engine.Error.result { try await send() }
                await deliver(.didSendChanges)
                try sent.get()
            }

            // swift-linter:disable:next untyped throws
            // REASON: the send drives the sync engine protocol's methods, which throw CloudKit's errors untyped.
            private func send() async throws {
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
