#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import SQLite_CloudKit
        package import Synchronization
        package import SQLite_SQL

        extension SQLite.Sync.Engine.Mock {
            package final class Database: CloudDatabase {
                package let state = Mutex(State())
                package let databaseScope: CKDatabase.Scope
                /// The container this database belongs to, held weakly because the container owns the database.
                private let _container = Mutex(Owner())
                let files: any SQLite.Sync.Files

                package init(
                    databaseScope: CKDatabase.Scope,
                    files: some SQLite.Sync.Files = SQLite.Sync.Memory()
                ) {
                    self.databaseScope = databaseScope
                    self.files = files
                }
            }
        }

        extension SQLite.Sync.Engine.Mock.Database {
            package func set(container: SQLite.Sync.Engine.Mock.Container) {
                _container.withLock { owner in
                    precondition(owner.container == nil)
                    owner.container = container
                }
            }

            package var container: SQLite.Sync.Engine.Mock.Container {
                guard let container = _container.withLock({ $0.container })
                // swift-linter:disable:next fatal error outside tests
                // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                else { fatalError("SQLite.Sync.Engine.Mock.Database has no container; call set(container:) first.") }
                return container
            }

            package func record(for recordID: CKRecord.ID) throws -> CKRecord {
                let accountStatus = container.accountStatus()
                guard accountStatus == .available
                else { throw ckError(forAccountStatus: accountStatus) }
                let record = try state.withLock { state throws(CKError) -> CKRecord in
                    guard let zone = state.storage[recordID.zoneID]
                    else { throw CKError(.zoneNotFound) }
                    guard let record = zone.records[recordID]
                    else { throw CKError(.unknownItem) }
                    guard let record = record.copy() as? CKRecord
                    // swift-linter:disable:next fatal error outside tests
                    // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                    else { fatalError("Could not copy CKRecord.") }
                    return record
                }

                try state.withLock { state throws(SQLite.Sync.Engine.Error) in
                    for key in record.allKeys() {
                        guard let assetData = state.assets[Asset.ID(recordID: record.recordID, key: key)]
                        else { continue }
                        let url = files.scratch.appending(path: UUID().uuidString)
                        try files.save(assetData, to: url)
                        record[key] = CKAsset(fileURL: url)
                    }
                }

                return record
            }

            package func records(
                for ids: [CKRecord.ID],
                desiredKeys: [CKRecord.FieldKey]?
            ) throws -> [CKRecord.ID: Result<CKRecord, any Swift.Error>] {
                let accountStatus = container.accountStatus()
                guard accountStatus == .available
                else { throw ckError(forAccountStatus: accountStatus) }

                guard ids.count < 200
                else { throw CKError(.limitExceeded) }

                var results: [CKRecord.ID: Result<CKRecord, any Swift.Error>] = [:]
                for id in ids {
                    results[id] = Result { try record(for: id) }
                }
                return results
            }

            package func modifyRecords(
                saving recordsToSave: [CKRecord] = [],
                deleting recordIDsToDelete: [CKRecord.ID] = [],
                savePolicy: CKModifyRecordsOperation.RecordSavePolicy = .ifServerRecordUnchanged,
                atomically: Bool = true
            ) throws -> (
                saveResults: [CKRecord.ID: Result<CKRecord, any Swift.Error>],
                deleteResults: [CKRecord.ID: Result<Void, any Swift.Error>]
            ) {
                let accountStatus = container.accountStatus()
                guard accountStatus == .available
                else { throw ckError(forAccountStatus: accountStatus) }

                guard (recordsToSave.count + recordIDsToDelete.count) < 200
                else {
                    throw CKError(.limitExceeded)
                }

                return state.withLock { state in
                    let previousStorage = state.storage
                    var saveResults: [CKRecord.ID: Result<CKRecord, any Swift.Error>] = [:]
                    var deleteResults: [CKRecord.ID: Result<Void, any Swift.Error>] = [:]

                    switch savePolicy {
                    case .ifServerRecordUnchanged:
                        for recordToSave in recordsToSave {
                            if let share = recordToSave as? CKShare {
                                let isSavingRootRecord = recordsToSave.contains(where: {
                                    $0.share?.recordID == share.recordID
                                })
                                let shareWasPreviouslySaved =
                                    state.storage[share.recordID.zoneID]?.records[share.recordID] != nil
                                guard shareWasPreviouslySaved || isSavingRootRecord
                                else {
                                    saveResults[recordToSave.recordID] = .failure(CKError(.invalidArguments))
                                    continue
                                }
                            } else if databaseScope == .shared,
                                recordToSave.parent == nil,
                                recordToSave.share == nil
                            {
                                saveResults[recordToSave.recordID] = .failure(CKError(.permissionFailure))
                                continue
                            }

                            guard state.storage[recordToSave.recordID.zoneID] != nil
                            else {
                                saveResults[recordToSave.recordID] = .failure(CKError(.zoneNotFound))
                                continue
                            }

                            let existingRecord = state.storage[recordToSave.recordID.zoneID]?.records[
                                recordToSave.recordID
                            ]

                            func saveRecordToDatabase() {
                                let hasReferenceViolation =
                                    recordToSave.parent.map { parent in
                                        state.storage[parent.recordID.zoneID]?.records[parent.recordID] == nil
                                            && !recordsToSave.contains { $0.recordID == parent.recordID }
                                    }
                                    ?? false
                                guard !hasReferenceViolation
                                else {
                                    saveResults[recordToSave.recordID] = .failure(CKError(.referenceViolation))
                                    return
                                }

                                func root(of record: CKRecord) -> CKRecord {
                                    guard let parent = record.parent
                                    else { return record }
                                    return (state.storage[parent.recordID.zoneID]?.records[parent.recordID]).map(
                                        root
                                    ) ?? record
                                }
                                func share(for rootRecord: CKRecord) -> CKShare? {
                                    for (_, record) in state.storage[rootRecord.recordID.zoneID]?.records ?? [:] {
                                        guard record.recordID == rootRecord.share?.recordID
                                        else { continue }
                                        return record as? CKShare
                                    }
                                    return nil
                                }
                                let rootRecord = root(of: recordToSave)
                                let share = share(for: rootRecord)
                                let isSavingShare = recordsToSave.contains { $0.recordID == share?.recordID }
                                if !isSavingShare,
                                    !(recordToSave is CKShare),
                                    let share,
                                    !(share.publicPermission == .readWrite
                                        || share.currentUserParticipant?.permission == .readWrite)
                                {
                                    saveResults[recordToSave.recordID] = .failure(CKError(.permissionFailure))
                                    return
                                }

                                guard let databaseCopy = recordToSave.copy() as? CKRecord
                                // swift-linter:disable:next fatal error outside tests
                                // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                                else { fatalError("Could not copy CKRecord.") }
                                databaseCopy._recordChangeTag = state.nextRecordChangeTag()

                                for key in databaseCopy.allKeys() {
                                    guard let assetURL = (databaseCopy[key] as? CKAsset)?.fileURL
                                    else { continue }
                                    // swift-linter:disable:next try optional
                                    // REASON: an asset whose file cannot be loaded is stored as missing, as CloudKit leaves it.
                                    let data = try? files.load(assetURL)
                                    state.assets[Asset.ID(recordID: databaseCopy.recordID, key: key)] = data
                                }

                                state.storage[recordToSave.recordID.zoneID]?.records[recordToSave.recordID] =
                                    databaseCopy
                                guard let savedCopy = databaseCopy.copy() as? CKRecord
                                // swift-linter:disable:next fatal error outside tests
                                // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                                else { fatalError("Could not copy CKRecord.") }
                                saveResults[recordToSave.recordID] = .success(savedCopy)

                                if let parent = recordToSave.parent,
                                    !recordsToSave.contains(where: { $0.recordID == parent.recordID }),
                                    let parentRecord = state.storage[parent.recordID.zoneID]?.records[parent.recordID]?
                                        .copy()
                                        as? CKRecord
                                {
                                    parentRecord._recordChangeTag = state.nextRecordChangeTag()
                                    state.storage[parent.recordID.zoneID]?.records[parent.recordID] = parentRecord
                                }
                            }

                            switch (existingRecord, recordToSave._recordChangeTag) {
                            case (.some(let existingRecord), .some(let recordToSaveChangeTag)):
                                if existingRecord._recordChangeTag == recordToSaveChangeTag {
                                    precondition(existingRecord._recordChangeTag != nil)
                                    saveRecordToDatabase()
                                } else {
                                    saveResults[recordToSave.recordID] = .failure(
                                        CKError(
                                            .serverRecordChanged,
                                            userInfo: [
                                                CKRecordChangedErrorServerRecordKey: existingRecord.copy() as Any,
                                                CKRecordChangedErrorClientRecordKey: recordToSave.copy(),
                                            ]
                                        )
                                    )
                                }

                            case (.some(let existingRecord), .none):
                                saveResults[recordToSave.recordID] = .failure(
                                    CKError(
                                        .serverRejectedRequest,
                                        userInfo: [
                                            CKRecordChangedErrorServerRecordKey: existingRecord.copy() as Any,
                                            CKRecordChangedErrorClientRecordKey: recordToSave.copy(),
                                        ]
                                    )
                                )

                            case (.none, .some):
                                saveResults[recordToSave.recordID] = .failure(CKError(.unknownItem))

                            case (.none, .none):
                                saveRecordToDatabase()
                            }
                        }

                    case .allKeys, .changedKeys:
                        // swift-linter:disable:next fatal error outside tests
                        // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                        fatalError("The mock database saves only with the policy that saves if the server record is unchanged.")

                    @unknown default:
                        // swift-linter:disable:next fatal error outside tests
                        // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                        fatalError("The mock database knows no other save policy.")
                    }
                    for recordIDToDelete in recordIDsToDelete {
                        guard state.storage[recordIDToDelete.zoneID] != nil
                        else {
                            deleteResults[recordIDToDelete] = .failure(CKError(.zoneNotFound))
                            continue
                        }
                        let hasReferenceViolation = !Set(
                            state.storage[recordIDToDelete.zoneID]?.records.values
                                .compactMap { $0.parent?.recordID == recordIDToDelete ? $0.recordID : nil }
                                ?? []
                        )
                        .subtracting(recordIDsToDelete)
                        .isEmpty

                        guard !hasReferenceViolation
                        else {
                            deleteResults[recordIDToDelete] = .failure(CKError(.referenceViolation))
                            continue
                        }
                        let recordToDelete = state.storage[recordIDToDelete.zoneID]?.records[recordIDToDelete]
                        state.storage[recordIDToDelete.zoneID]?.records[recordIDToDelete] = nil
                        deleteResults[recordIDToDelete] = .success(())
                        if let recordType = recordToDelete?.recordType {
                            state.recordDeletion(recordIDToDelete, recordType)
                        }

                        if databaseScope == .shared,
                            let shareToDelete = recordToDelete as? CKShare,
                            shareToDelete.recordID.zoneID.ownerName == CKCurrentUserDefaultName
                        {
                            func deleteRecords(referencing recordID: CKRecord.ID) {
                                for recordToDelete in (state.storage[recordIDToDelete.zoneID]?.records ?? [:]).values {
                                    guard
                                        recordToDelete.share?.recordID == recordID
                                            || recordToDelete.parent?.recordID == recordID
                                    else {
                                        continue
                                    }
                                    state.storage[recordIDToDelete.zoneID]?.records[recordToDelete.recordID] = nil
                                    deleteResults[recordToDelete.recordID] = .success(())
                                    state.recordDeletion(recordIDToDelete, recordToDelete.recordType)
                                    deleteRecords(referencing: recordToDelete.recordID)
                                }
                            }
                            deleteRecords(referencing: shareToDelete.recordID)
                        }
                    }

                    guard atomically
                    else {
                        return (saveResults: saveResults, deleteResults: deleteResults)
                    }

                    let affectedZones = Set(
                        recordsToSave.map(\.recordID.zoneID) + recordIDsToDelete.map(\.zoneID)
                    )
                    for zoneID in affectedZones {
                        let saveResultsInZone = saveResults.filter { recordID, _ in recordID.zoneID == zoneID }
                        let deleteResultsInZone = deleteResults.filter { recordID, _ in
                            recordID.zoneID == zoneID
                        }
                        let saveSuccessRecordIDs = saveResultsInZone.compactMap { recordID, result in
                            if case .success = result { recordID } else { nil }
                        }
                        let deleteSuccessRecordIDs = deleteResultsInZone.compactMap { recordID, result in
                            if case .success = result { recordID } else { nil }
                        }
                        guard
                            saveSuccessRecordIDs.count != saveResultsInZone.count
                                || deleteSuccessRecordIDs.count != deleteResultsInZone.count
                        else {
                            continue
                        }
                        for saveSuccessRecordID in saveSuccessRecordIDs {
                            saveResults[saveSuccessRecordID] = .failure(CKError(.batchRequestFailed))
                        }
                        for deleteSuccessRecordID in deleteSuccessRecordIDs {
                            deleteResults[deleteSuccessRecordID] = .failure(CKError(.batchRequestFailed))
                        }
                        state.storage[zoneID]?.records = previousStorage[zoneID]?.records ?? [:]
                    }
                    return (saveResults: saveResults, deleteResults: deleteResults)
                }
            }

            package func modifyRecordZones(
                saving recordZonesToSave: [CKRecordZone] = [],
                deleting recordZoneIDsToDelete: [CKRecordZone.ID] = []
            ) throws -> (
                saveResults: [CKRecordZone.ID: Result<CKRecordZone, any Swift.Error>],
                deleteResults: [CKRecordZone.ID: Result<Void, any Swift.Error>]
            ) {
                let accountStatus = container.accountStatus()
                guard accountStatus == .available
                else { throw ckError(forAccountStatus: accountStatus) }

                return state.withLock { state in
                    var saveResults: [CKRecordZone.ID: Result<CKRecordZone, any Swift.Error>] = [:]
                    var deleteResults: [CKRecordZone.ID: Result<Void, any Swift.Error>] = [:]

                    for recordZoneToSave in recordZonesToSave {
                        state.storage[recordZoneToSave.zoneID] =
                            state.storage[recordZoneToSave.zoneID] ?? Zone(zone: recordZoneToSave)
                        saveResults[recordZoneToSave.zoneID] = .success(recordZoneToSave)
                    }

                    for recordZoneIDsToDelete in recordZoneIDsToDelete {
                        guard state.storage[recordZoneIDsToDelete] != nil
                        else {
                            deleteResults[recordZoneIDsToDelete] = .failure(CKError(.zoneNotFound))
                            continue
                        }
                        state.storage[recordZoneIDsToDelete] = nil
                        deleteResults[recordZoneIDsToDelete] = .success(())
                    }

                    return (saveResults: saveResults, deleteResults: deleteResults)
                }
            }

            package nonisolated static func == (lhs: SQLite.Sync.Engine.Mock.Database, rhs: SQLite.Sync.Engine.Mock.Database) -> Bool {
                lhs === rhs
            }

            package nonisolated func hash(into hasher: inout Hasher) {
                hasher.combine(ObjectIdentifier(self))
            }
        }

        private func ckError(forAccountStatus accountStatus: CKAccountStatus) -> CKError {
            switch accountStatus {
            case .couldNotDetermine, .restricted, .noAccount:
                return CKError(.notAuthenticated)

            case .temporarilyUnavailable:
                return CKError(.accountTemporarilyUnavailable)

            case .available:
                // swift-linter:disable:next fatal error outside tests
                // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                fatalError("An available account has no account error.")

            @unknown default:
                // swift-linter:disable:next fatal error outside tests
                // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                fatalError("The mock database knows no other account status.")
            }
        }
    #endif
#endif
