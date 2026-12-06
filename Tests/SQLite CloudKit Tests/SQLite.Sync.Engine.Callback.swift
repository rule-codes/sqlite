#if CloudKit && canImport(CloudKit)
    import Synchronization
    import CloudKit
    import ISO_9075_Call_Level_Interface
    import SQL
    import SQLite
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import Testing

    extension SQL.Keyed.Table where PrimaryKey.QueryOutput: SQLite.Sync.Identifier {
        static func recordID(
            for id: PrimaryKey.QueryOutput,
            zoneID: CKRecordZone.ID? = nil
        ) -> CKRecord.ID {
            CKRecord.ID(
                recordName: name(for: id),
                zoneID: zoneID ?? SQLite.Sync.Engine.defaultTestZone.zoneID
            )
        }
    }

    extension SQLite.Sync.Engine {
        struct Callback {
            fileprivate let operation: @Sendable () async -> Void

            func notify() async {
                await operation()
            }
        }

        func modifyRecordZones(
            scope: CKDatabase.Scope,
            saving recordZonesToSave: [CKRecordZone] = [],
            deleting recordZoneIDsToDelete: [CKRecordZone.ID] = []
                // swift-linter:disable:next untyped throws
                // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
        ) throws -> Callback {
            let syncEngine = mock(for: scope)
            let (saveResults, deleteResults) = try syncEngine.database.modifyRecordZones(
                saving: recordZonesToSave,
                deleting: recordZoneIDsToDelete
            )
            return Callback {
                await syncEngine.parent.handleEvent(
                    .fetchedDatabaseChanges(
                        // swift-linter:disable:next try optional
                        // REASON: The nil is intended: a failed lookup in this mock means the record or zone is absent.
                        modifications: saveResults.values.compactMap { try? $0.get().zoneID },
                        deletions: deleteResults.compactMap { zoneID, result in
                            if case .success = result { (zoneID, .deleted) } else { nil }
                        }
                    ),
                    syncEngine: syncEngine
                )
            }
        }

        func modifyRecords(
            scope: CKDatabase.Scope,
            saving recordsToSave: [CKRecord] = [],
            deleting recordIDsToDelete: [CKRecord.ID] = [],
            atomically: Bool = true
                // swift-linter:disable:next untyped throws
                // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
        ) throws -> Callback {
            let syncEngine = mock(for: scope)
            let recordsToDeleteByID = Dictionary(
                grouping: syncEngine.database.state.withLock { state in
                    recordIDsToDelete.compactMap { recordID in
                        state.storage[recordID.zoneID]?.records[recordID]
                    }
                },
                by: \.recordID
            )
            .compactMapValues(\.first)
            let (saveResults, deleteResults) = try syncEngine.database.modifyRecords(
                saving: recordsToSave,
                deleting: recordIDsToDelete,
                atomically: atomically
            )
            return Callback {
                let savedRecordIDs = saveResults.compactMap { recordID, result in
                    if case .success = result { recordID } else { nil }
                }
                let deletedRecordIDs = deleteResults.compactMap { recordID, result in
                    if case .success = result { recordID } else { nil }
                }
                let freshRecords =
                    // swift-linter:disable:next try optional
                    // REASON: The nil is intended: a failed lookup in this mock means the record or zone is absent.
                    (try? syncEngine.database.records(
                        for: savedRecordIDs + deletedRecordIDs,
                        desiredKeys: nil
                    )) ?? [:]
                await syncEngine.parent.handleEvent(
                    .fetchedRecordZoneChanges(
                        modifications: savedRecordIDs.compactMap { recordID in
                            // swift-linter:disable:next try optional
                            // REASON: The nil is intended: a failed lookup in this mock means the record or zone is absent.
                            try? freshRecords[recordID]?.get()
                        },
                        deletions: deletedRecordIDs.compactMap { recordID in
                            // swift-linter:disable:next try optional
                            // REASON: The nil is intended: a failed lookup in this mock means the record or zone is absent.
                            (try? freshRecords[recordID]?.get()) == nil
                                ? recordsToDeleteByID[recordID].map { (recordID, $0.recordType) }
                                : nil
                        }
                    ),
                    syncEngine: syncEngine
                )
            }
        }
    }

    extension SQLite.Sync.Engine.Mock.Engine {
        func assertFetchChangesScopes(
            _ scopes: [CKSyncEngine.FetchChangesOptions.Scope],
            sourceLocation: SourceLocation = #_sourceLocation
        ) {
            _fetchChangesScopes.withLock { fetchChangesScopes in
                #expect(scopes == fetchChangesScopes, sourceLocation: sourceLocation)
                fetchChangesScopes.removeAll()
            }
        }

        func assertAcceptedShareMetadata(
            _ shareMetadata: Set<ShareMetadata>,
            sourceLocation: SourceLocation = #_sourceLocation
        ) {
            _acceptedShareMetadata.withLock { acceptedShareMetadata in
                #expect(shareMetadata == acceptedShareMetadata, sourceLocation: sourceLocation)
                acceptedShareMetadata.removeAll()
            }
        }
    }

    extension SQLite.Sync.Engine.Mock.Engine.State {
        func assertPendingRecordZoneChanges(
            _ changes: Set<CKSyncEngine.PendingRecordZoneChange>,
            sourceLocation: SourceLocation = #_sourceLocation
        ) {
            let pending = pendingRecordZoneChanges
            #expect(changes == Set(pending), sourceLocation: sourceLocation)
            remove(pendingRecordZoneChanges: pending)
        }

        func assertPendingDatabaseChanges(
            _ changes: Set<CKSyncEngine.PendingDatabaseChange>,
            sourceLocation: SourceLocation = #_sourceLocation
        ) {
            let pending = pendingDatabaseChanges
            #expect(changes == Set(pending), sourceLocation: sourceLocation)
            remove(pendingDatabaseChanges: pending)
        }
    }

    extension UserDatabase {
        /// A write as the app makes it: the sync engine's triggers see it and queue it for CloudKit.
        func userWrite<T: Sendable>(
            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
            _ updates: @Sendable (borrowing SQLite.Connection) throws -> T
                // swift-linter:disable:next untyped throws
                // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
        ) async throws -> T {
            try await $_isSynchronizingChanges.withValue(false) {
                // swift-linter:disable:next untyped throws
                // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
                try await database.write { (connection: borrowing SQLite.Connection) throws -> T in
                    try updates(connection)
                }
            }
        }
    }

    extension Result {
        var error: Failure? {
            switch self {
            case .success: nil
            case .failure(let error): error
            }
        }
    }
#endif
