#if CloudKit
    #if canImport(CloudKit)
        public import CloudKit
        public import IETF_RFC_4122
        public import OSLog
        public import SQL
        public import SQLite
        public import SQLite_CloudKit
        public import SQLite_SQL
        import OrderedCollections
        import Synchronization

        extension SQLite.Sync.Engine {
            /// An engine on mock CloudKit databases, for previews and tests: nothing leaves the device.
            public convenience init<
                each T1: SQL.Keyed.Table & _SendableMetatype,
                each T2: SQL.Keyed.Table & _SendableMetatype
            >(
                for database: SQLite.Database,
                tables: repeat (each T1).Type,
                privateTables: repeat (each T2).Type,
                containerIdentifier: String? = nil,
                defaultZone: CKRecordZone = CKRecordZone(zoneName: "org.swift-institute.SQLite.defaultZone"),
                logger: Logger = Logger(subsystem: "org.swift-institute.SQLite", category: "CloudKit"),
                files: some SQLite.Sync.Files = SQLite.Sync.Disk(),
                now: @escaping @Sendable () -> Date = Date.init,
                uuid: @escaping @Sendable () -> IETF.RFC.`4122`.UUID = IETF.RFC.`4122`.UUID.random,
                clock: some Clock<Duration> = ContinuousClock(),
                context: Context
            ) async throws(Error)
            where
                repeat (each T1).PrimaryKey.QueryOutput: SQLite.Sync.Identifier,
                repeat (each T1).TableColumns.PrimaryColumn: SQL.Columns.Writable,
                repeat (each T2).PrimaryKey.QueryOutput: SQLite.Sync.Identifier,
                repeat (each T2).TableColumns.PrimaryColumn: SQL.Columns.Writable
            {
                var allTables: [any SQLite.Sync.Table] = []
                var allPrivateTables: [any SQLite.Sync.Table] = []
                for table in repeat each tables {
                    allTables.append(SQLite.Sync.Entry(for: table))
                }
                for privateTable in repeat each privateTables {
                    allPrivateTables.append(SQLite.Sync.Entry(for: privateTable))
                }
                let userDatabase = UserDatabase(database: database)
                let privateDatabase = SQLite.Sync.Engine.Mock.Database(databaseScope: .private, files: files)
                let sharedDatabase = SQLite.Sync.Engine.Mock.Database(databaseScope: .shared, files: files)
                let container = SQLite.Sync.Engine.Mock.Container(
                    containerIdentifier: containerIdentifier ?? "iCloud.org.swift-institute.SQLite.tests",
                    privateCloudDatabase: privateDatabase,
                    sharedCloudDatabase: sharedDatabase
                )
                privateDatabase.set(container: container)
                sharedDatabase.set(container: container)
                try await self.init(
                    container: container,
                    defaultZone: defaultZone,
                    defaultSyncEngines: { _, syncEngine in
                        (
                            private: SQLite.Sync.Engine.Mock.Engine(
                                database: privateDatabase,
                                parent: syncEngine,
                                state: SQLite.Sync.Engine.Mock.Engine.State()
                            ),
                            shared: SQLite.Sync.Engine.Mock.Engine(
                                database: sharedDatabase,
                                parent: syncEngine,
                                state: SQLite.Sync.Engine.Mock.Engine.State()
                            )
                        )
                    },
                    userDatabase: userDatabase,
                    logger: logger,
                    delegate: nil,
                    tables: allTables,
                    privateTables: allPrivateTables,
                    files: files,
                    now: now,
                    uuid: uuid,
                    clock: clock,
                    context: context
                )
                try await install()
                if context != .test {
                    _ = try launch()
                }

            }
        }

        extension SQLite.Sync.Engine {
            package func send(
                options: CKSyncEngine.SendChangesOptions = CKSyncEngine.SendChangesOptions(),
                zoneChangesIn scope: CKDatabase.Scope,
                forceAtomicByZone: Bool? = nil,
                fileID: StaticString = #fileID,
                filePath: StaticString = #filePath,
                line: UInt = #line,
                column: UInt = #column
                    // swift-linter:disable:next untyped throws
                    // REASON: the helper drives the sync engine protocol's methods, which throw CloudKit's errors untyped.
            ) async throws -> SendRecordsCallback {
                let syncEngine = mock(for: scope)
                precondition(
                    !syncEngine.state.pendingRecordZoneChanges.isEmpty,
                    "Processing empty set of record zone changes.",
                    file: fileID,
                    line: line
                )
                let accountStatus = try await container.accountStatus()
                guard accountStatus == .available
                else { throw Error.accountUnavailable(accountStatus) }

                var batch = await nextRecordZoneChangeBatch(
                    reason: .scheduled,
                    syncEngine: {
                        switch scope {
                        case .private:
                            `private`

                        case .shared:
                            shared

                        case .public:
                            // swift-linter:disable:next fatal error outside tests
                            // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                            fatalError("Public database not supported in tests.")

                        @unknown default:
                            // swift-linter:disable:next fatal error outside tests
                            // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                            fatalError("Unknown database scope not supported in tests.")
                        }
                    }(),
                    options: options
                )
                if let forceAtomicByZone {
                    batch?.atomicByZone = forceAtomicByZone
                }
                guard let batch
                else {
                    return SendRecordsCallback {}
                }

                let (saveResults, deleteResults) = try syncEngine.database.modifyRecords(
                    saving: batch.recordsToSave,
                    deleting: batch.recordIDsToDelete,
                    savePolicy: .ifServerRecordUnchanged,
                    atomically: batch.atomicByZone
                )

                var savedRecords: [CKRecord] = []
                var failedRecordSaves: [(record: CKRecord, error: CKError)] = []
                var deletedRecordIDs: [CKRecord.ID] = []
                var failedRecordDeletes: [CKRecord.ID: CKError] = [:]
                for (recordID, result) in saveResults {
                    switch result {
                    case .success(let record):
                        savedRecords.append(record)

                    case .failure(let error as CKError):
                        guard let record = batch.recordsToSave.first(where: { $0.recordID == recordID })
                        // swift-linter:disable:next fatal error outside tests
                        // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                        else { fatalError("\(recordID.debugDescription) not found in pending changes") }
                        failedRecordSaves.append((record: record, error: error))

                    case .failure:
                        // swift-linter:disable:next fatal error outside tests
                        // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                        fatalError("Mocks should only raise 'CKError' values.")
                    }
                }
                for (recordID, result) in deleteResults {
                    switch result {
                    case .success:
                        deletedRecordIDs.append(recordID)

                    case .failure(let error as CKError):
                        failedRecordDeletes[recordID] = error

                    case .failure:
                        // swift-linter:disable:next fatal error outside tests
                        // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                        fatalError("Mocks should only raise 'CKError' values.")
                    }
                }
                syncEngine.state.remove(
                    pendingRecordZoneChanges: savedRecords.map { .saveRecord($0.recordID) }
                )
                syncEngine.state.remove(
                    pendingRecordZoneChanges: failedRecordSaves.map { .saveRecord($0.record.recordID) }
                )
                syncEngine.state.remove(
                    pendingRecordZoneChanges: deletedRecordIDs.map { .deleteRecord($0) }
                )
                syncEngine.state.remove(
                    pendingRecordZoneChanges: failedRecordDeletes.keys.map { .deleteRecord($0) }
                )

                return SendRecordsCallback { [savedRecords, failedRecordSaves, deletedRecordIDs, failedRecordDeletes] in
                    await syncEngine.parent
                        .handleEvent(
                            .sentRecordZoneChanges(
                                savedRecords: savedRecords,
                                failedRecordSaves: failedRecordSaves,
                                deletedRecordIDs: deletedRecordIDs,
                                failedRecordDeletes: failedRecordDeletes
                            ),
                            syncEngine: syncEngine
                        )
                }
            }

            package func process(
                options: CKSyncEngine.SendChangesOptions = CKSyncEngine.SendChangesOptions(),
                zoneChangesIn scope: CKDatabase.Scope,
                forceAtomicByZone: Bool? = nil,
                fileID: StaticString = #fileID,
                filePath: StaticString = #filePath,
                line: UInt = #line,
                column: UInt = #column
                    // swift-linter:disable:next untyped throws
                    // REASON: the helper drives the sync engine protocol's methods, which throw CloudKit's errors untyped.
            ) async throws {
                try await send(
                    options: options,
                    zoneChangesIn: scope,
                    forceAtomicByZone: forceAtomicByZone,
                    fileID: fileID,
                    filePath: filePath,
                    line: line,
                    column: column
                )
                .receive()
            }

            package func process(
                databaseChangesIn scope: CKDatabase.Scope,
                fileID: StaticString = #fileID,
                filePath: StaticString = #filePath,
                line: UInt = #line,
                column: UInt = #column
                    // swift-linter:disable:next untyped throws
                    // REASON: the helper drives the sync engine protocol's methods, which throw CloudKit's errors untyped.
            ) async throws {
                let syncEngine = mock(for: scope)
                precondition(
                    !syncEngine.state.pendingDatabaseChanges.isEmpty,
                    "Processing empty set of database changes.",
                    file: fileID,
                    line: line
                )
                let accountStatus = try await container.accountStatus()
                guard accountStatus == .available
                else { throw Error.accountUnavailable(accountStatus) }

                var zonesToSave: [CKRecordZone] = []
                var zoneIDsToDelete: [CKRecordZone.ID] = []
                for pendingDatabaseChange in syncEngine.state.pendingDatabaseChanges {
                    switch pendingDatabaseChange {
                    case .saveZone(let zone):
                        zonesToSave.append(zone)

                    case .deleteZone(let zoneID):
                        zoneIDsToDelete.append(zoneID)

                    @unknown default:
                        // swift-linter:disable:next fatal error outside tests
                        // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                        fatalError("Unsupported pendingDatabaseChange: \(pendingDatabaseChange)")
                    }
                }
                let results:
                    (
                        saveResults: [CKRecordZone.ID: Result<CKRecordZone, any Swift.Error>],
                        deleteResults: [CKRecordZone.ID: Result<Void, any Swift.Error>]
                    ) = try syncEngine.database.modifyRecordZones(
                        saving: zonesToSave,
                        deleting: zoneIDsToDelete
                    )
                var savedZones: [CKRecordZone] = []
                var failedZoneSaves: [(zone: CKRecordZone, error: CKError)] = []
                var deletedZoneIDs: [CKRecordZone.ID] = []
                var failedZoneDeletes: [CKRecordZone.ID: CKError] = [:]
                for (zoneID, saveResult) in results.saveResults {
                    switch saveResult {
                    case .success(let zone):
                        savedZones.append(zone)

                    case .failure(let error as CKError):
                        guard let zone = zonesToSave.first(where: { $0.zoneID == zoneID })
                        else { throw error }
                        failedZoneSaves.append((zone, error))

                    case .failure(let error):
                        throw error
                    }
                }
                for (zoneID, deleteResult) in results.deleteResults {
                    switch deleteResult {
                    case .success:
                        deletedZoneIDs.append(zoneID)

                    case .failure(let error as CKError):
                        failedZoneDeletes[zoneID] = error

                    case .failure(let error):
                        throw error
                    }
                }

                syncEngine.state.remove(pendingDatabaseChanges: savedZones.map { .saveZone($0) })
                syncEngine.state.remove(pendingDatabaseChanges: deletedZoneIDs.map { .deleteZone($0) })

                await syncEngine.parent
                    .handleEvent(
                        .sentDatabaseChanges(
                            savedZones: savedZones,
                            failedZoneSaves: failedZoneSaves,
                            deletedZoneIDs: deletedZoneIDs,
                            failedZoneDeletes: failedZoneDeletes
                        ),
                        syncEngine: syncEngine
                    )
            }

            package var `private`: SQLite.Sync.Engine.Mock.Engine {
                guard let syncEngine = engines.withLock({ $0.private }) as? SQLite.Sync.Engine.Mock.Engine
                // swift-linter:disable:next fatal error outside tests
                // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                else { fatalError("The private sync engine is not a SQLite.Sync.Engine.Mock.Engine.") }
                return syncEngine
            }
            package var shared: SQLite.Sync.Engine.Mock.Engine {
                guard let syncEngine = engines.withLock({ $0.shared }) as? SQLite.Sync.Engine.Mock.Engine
                // swift-linter:disable:next fatal error outside tests
                // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                else { fatalError("The shared sync engine is not a SQLite.Sync.Engine.Mock.Engine.") }
                return syncEngine
            }

            package func mock(for scope: CKDatabase.Scope) -> SQLite.Sync.Engine.Mock.Engine {
                switch scope {
                case .public:
                    // swift-linter:disable:next fatal error outside tests
                    // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                    fatalError("Public database not supported in sync engines.")

                case .private:
                    `private`

                case .shared:
                    shared

                @unknown default:
                    // swift-linter:disable:next fatal error outside tests
                    // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                    fatalError("Unknown database scope not supported in sync engines.")
                }
            }
        }
    #endif
#endif
