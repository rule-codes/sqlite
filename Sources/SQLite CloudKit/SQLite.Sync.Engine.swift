#if CloudKit
    #if canImport(CloudKit)
        public import SQLite
        public import SQLite_SQL
        public import CloudKit
        import Byte
        import Graph
        import Index
        public import OSLog
        public import IETF_RFC_4122
        import Observation
        public import SQL
        import SQL_Macros
        import SwiftData
        package import Synchronization
        import TabularData
        import Time
        public import ISO_9075_Call_Level_Interface
        package import Path

        extension SQLite.Sync {
            public final class Engine: Observable, Sendable {
                package let userDatabase: UserDatabase
                package let logger: Logger
                package let metadatabase: UserDatabase
                private let temporaryMetadatabase: URL?
                package let registry: SQLite.Sync.Registry
                package let order: [String: Int]
                let foreignKeysByTableName: [String: [ForeignKey]]
                package let defaultZone: CKRecordZone
                let delegate: any SQLite.Sync.Engine.Delegate
                let defaultSyncEngines:
                    @Sendable (UserDatabase, SQLite.Sync.Engine)
                        -> (private: any SyncEngineProtocol, shared: any SyncEngineProtocol)
                package let container: any CloudContainer
                public let context: Context
                let files: any SQLite.Sync.Files
                let now: @Sendable () -> Date
                let uuid: @Sendable () -> IETF.RFC.`4122`.UUID
                let clock: any Clock<Duration>
                private let observationRegistrar = ObservationRegistrar()
                // SAFETY: SQLite triggers call didUpdate and didDelete synchronously on the writer's connection, and isRunning, lastError, stop() and the deinit are synchronous; no await inside.
                package let state = Mutex(SQLite.Sync.Engine.State())

                public convenience init<
                    each T1: SQL.Keyed.Table & _SendableMetatype,
                    each T2: SQL.Keyed.Table & _SendableMetatype
                >(
                    for database: SQLite.Database,
                    tables: repeat (each T1).Type,
                    privateTables: repeat (each T2).Type,
                    containerIdentifier: String? = nil,
                    defaultZone: CKRecordZone = CKRecordZone(zoneName: "codes.rule.SQLite.defaultZone"),
                    start: SQLite.Sync.Engine.Start = .now,
                    delegate: some SQLite.Sync.Engine.Delegate = SQLite.Sync.Engine.Reset(),
                    logger: Logger = Logger(subsystem: "codes.rule.SQLite", category: "CloudKit"),
                    files: some SQLite.Sync.Files = SQLite.Sync.Disk(),
                    now: @escaping @Sendable () -> Date = Date.init,
                    uuid: @escaping @Sendable () -> IETF.RFC.`4122`.UUID = IETF.RFC.`4122`.UUID.random,
                    clock: some Clock<Duration> = ContinuousClock()
                ) async throws(Error)
                where
                    repeat (each T1).PrimaryKey.QueryOutput: SQLite.Sync.Identifier,
                    repeat (each T1).Definition.Primary: SQL.Columns.Writable,
                    repeat (each T2).PrimaryKey.QueryOutput: SQLite.Sync.Identifier,
                    repeat (each T2).Definition.Primary: SQL.Columns.Writable
                {
                    let containerIdentifier =
                        containerIdentifier
                        ?? ModelConfiguration(groupContainer: .automatic).cloudKitContainerIdentifier
                    let registry = SQLite.Sync.Registry(
                        tables: repeat each tables,
                        privateTables: repeat each privateTables
                    )
                    let userDatabase = UserDatabase(database: database)

                    guard let containerIdentifier else {
                        throw SQLite.Sync.Engine.Error.schema(.noCloudKitContainer)
                    }

                    let container = CKContainer(identifier: containerIdentifier)
                    try await self.init(
                        container: container,
                        defaultZone: defaultZone,
                        defaultSyncEngines: { metadatabase, syncEngine in
                            func restored(_ scope: CKDatabase.Scope) -> CKSyncEngine.State.Serialization? {
                                do throws(SQLite.Sync.Engine.Error) {
                                    return try State.Serialization.stored(scope, in: metadatabase)
                                } catch {
                                    return nil
                                }
                            }
                            return (
                                private: CKSyncEngine(
                                    CKSyncEngine.Configuration(
                                        database: container.privateCloudDatabase,
                                        stateSerialization: restored(.private),
                                        delegate: syncEngine
                                    )
                                ),
                                shared: CKSyncEngine(
                                    CKSyncEngine.Configuration(
                                        database: container.sharedCloudDatabase,
                                        stateSerialization: restored(.shared),
                                        delegate: syncEngine
                                    )
                                )
                            )
                        },
                        userDatabase: userDatabase,
                        logger: logger,
                        delegate: delegate,
                        tables: registry,
                        files: files,
                        now: now,
                        uuid: uuid,
                        clock: clock,
                        context: .live
                    )
                    try await install()
                    if start == .now {
                        _ = try launch()
                    }
                }

                package init(
                    container: some CloudContainer,
                    defaultZone: CKRecordZone,
                    defaultSyncEngines:
                        @escaping @Sendable (
                            UserDatabase,
                            SQLite.Sync.Engine
                        ) -> (private: any SyncEngineProtocol, shared: any SyncEngineProtocol),
                    userDatabase: UserDatabase,
                    logger: Logger,
                    delegate: some SQLite.Sync.Engine.Delegate,
                    tables registry: SQLite.Sync.Registry,
                    files: some SQLite.Sync.Files = SQLite.Sync.Disk(),
                    now: @escaping @Sendable () -> Date = Date.init,
                    uuid: @escaping @Sendable () -> IETF.RFC.`4122`.UUID = IETF.RFC.`4122`.UUID.random,
                    clock: some Clock<Duration> = ContinuousClock(),
                    context: Context = .live
                ) async throws(Error) {
                    self.registry = registry
                    self.delegate = delegate

                    let foreignKeysByTableName = Dictionary(
                        uniqueKeysWithValues: try await userDatabase.read { db in
                            func open<T>(
                                _: some SQLite.Sync.Table<T>,
                                _ db: borrowing SQLite.Connection
                            ) throws(Error) -> (String, [ForeignKey]) {
                                (
                                    T.primary.name,
                                    try SQLite.Sync.Engine.Error.lift {
                                        try SQLite.Pragma.Foreign.Key.List<T>
                                            .join(SQLite.Pragma.Table.Info<T>.all) { $0.from.eq($1.name) }
                                            .select {
                                                ForeignKey.Columns(
                                                    table: $0.table,
                                                    from: $0.from,
                                                    to: $0.to,
                                                    onUpdate: $0.update,
                                                    onDelete: $0.delete,
                                                    isNotNull: $1.isNotNull
                                                )
                                            }
                                            .fetch.all(db)
                                    }
                                )
                            }
                            var foreignKeys: [(String, [ForeignKey])] = []
                            foreignKeys.reserveCapacity(registry.all.count)
                            for table in registry.all {
                                foreignKeys.append(try open(table, db))
                            }
                            return foreignKeys
                        }
                    )
                    self.container = container
                    self.defaultZone = defaultZone
                    self.defaultSyncEngines = defaultSyncEngines
                    self.userDatabase = userDatabase
                    self.logger = logger
                    self.context = context
                    self.files = files
                    self.now = now
                    self.uuid = uuid
                    self.clock = clock
                    guard userDatabase.path != nil || context != .live
                    else {
                        throw SQLite.Sync.Engine.Error.underlying(SQLite.Sync.Engine.Error.Memory())
                    }
                    let metadatabaseURL = try await URL.metadatabase(
                        userDatabase: userDatabase,
                        containerIdentifier: container.containerIdentifier
                    )
                    let metadatabase = try defaultMetadatabase(
                        logger: logger,
                        url: metadatabaseURL,
                        context: context
                    )
                    self.temporaryMetadatabase = metadatabaseURL.isTemporaryMetadatabase ? metadatabaseURL : nil
                    try await metadatabase.write { db in try prepare(metadatabase: db) }
                    self.metadatabase = metadatabase
                    self.foreignKeysByTableName = foreignKeysByTableName
                    order = try topologicalOrder(
                        names: registry.all.map { $0.base.primary.name },
                        foreignKeysByTableName: foreignKeysByTableName
                    )
                    try validateSchema()
                    let boundary = SQLite.Boundary(
                        commit: { [weak self] db in self?.hand(over: db) },
                        rollback: { [weak self] in self?.state.withLock { $0.collected = [] } }
                    )
                    state.withLock { $0.boundary = boundary }
                    userDatabase.database.watch(boundary)
                }

                deinit {
                    let (observer, tasks, boundary) = state.withLock { ($0.observer, $0.takeTasks(), $0.boundary) }
                    if let boundary { userDatabase.database.unwatch(boundary) }
                    observer?()
                    for task in tasks { task.cancel() }
                    if let temporaryMetadatabase {
                        for suffix in ["", "-wal", "-shm", "-journal"] {
                            do {
                                try FileManager.default.removeItem(
                                    atPath: temporaryMetadatabase.path(percentEncoded: false) + suffix
                                )
                            } catch {}
                        }
                    }
                }
            }
        }

        extension SQLite.Sync.Engine {
            nonisolated package func install() async throws(Error) {
                try await userDatabase.write(transaction: .omitted) { db in
                    try self.attach(on: db)
                }
                try await userDatabase.write { db in
                    try self.createTriggers(on: db)
                }
            }

            nonisolated package func install(on db: borrowing SQLite.Connection) throws(Error) {
                try attach(on: db)
                try createTriggers(on: db)
            }

            nonisolated func attach(on db: borrowing SQLite.Connection) throws(Error) {
                let attachedMetadatabasePath: String? =
                    try SQLite.Sync.Engine.Error.lift {
                        try SQLite.Pragma.Database.List
                            .where { $0.name.eq(String.sqliteCloudKitSchemaName) }
                            .select(\.file)
                            .fetch.one(db)
                    }
                let metadatabasePath = metadatabase.path?.string ?? ""
                if let attachedMetadatabasePath {
                    let metadatabaseName = URL(filePath: metadatabasePath).lastPathComponent
                    let attachedMetadatabaseName = URL(filePath: attachedMetadatabasePath).lastPathComponent
                    if metadatabaseName != attachedMetadatabaseName {
                        throw SQLite.Sync.Engine.Error.schema(
                            SQLite.Sync.Engine.Schema.Error(
                                reason: .metadatabaseMismatch(
                                    attachedPath: attachedMetadatabasePath,
                                    syncEngineConfiguredPath: metadatabasePath
                                ),
                                debugDescription: """
                                    Metadatabase attached in 'prepareDatabase' does not match metadatabase prepared in \
                                    'SQLite.Sync.Engine.init'. Are different CloudKit container identifiers being provided?
                                    """
                            )
                        )
                    }
                } else {
                    try SQLite.Sync.Engine.Error.lift {
                        try #sql(
                            """
                            ATTACH DATABASE \(bind: metadatabasePath) AS \(quote: .sqliteCloudKitSchemaName)
                            """
                        )
                        .execute(db)
                    }
                }
                db.add(function: $currentTime)
                db.add(function: SQLite.Sync.Engine.$isSynchronizing)
                db.add(function: $didUpdate)
                db.add(function: $didDelete)
                db.add(function: $hasPermission)
                db.add(function: $currentZoneName)
                db.add(function: $currentOwnerName)
            }

            nonisolated func createTriggers(on db: borrowing SQLite.Connection) throws(Error) {
                for trigger in SQLite.Sync.Metadata.callbackTriggers(for: self) {
                    try SQLite.Sync.Engine.Error.lift { try trigger.execute(db) }
                }

                for table in registry.all {
                    try table.base.createTriggers(
                        foreignKeysByTableName: foreignKeysByTableName,
                        defaultZone: defaultZone,
                        privates: registry.privates,
                        db: db
                    )
                }
            }

            public func start() async throws(Error) {
                try await launch().value
            }

            public var isSendingChanges: Bool {
                observationRegistrar.access(self, keyPath: \.isSendingChanges)
                return state.withLock { $0.sending > 0 }
            }

            public var isFetchingChanges: Bool {
                observationRegistrar.access(self, keyPath: \.isFetchingChanges)
                return state.withLock { $0.fetching > 0 }
            }

            public var isSynchronizing: Bool {
                isSendingChanges || isFetchingChanges
            }

            public func stop() {
                let tasks: [Task<Void, Never>]? = observationRegistrar.withMutation(of: self, keyPath: \.isRunning) {
                    state.withLock { state in
                        guard state.engines.isRunning else { return nil }
                        state.engines = SQLite.Sync.Engine.Pair()
                        state.collected = []
                        return state.takeTasks()
                    }
                }
                for task in tasks ?? [] { task.cancel() }
            }

            public var isRunning: Bool {
                observationRegistrar.access(self, keyPath: \.isRunning)
                return state.withLock { $0.engines.isRunning }
            }

            public var lastError: SQLite.Sync.Engine.Error? {
                observationRegistrar.access(self, keyPath: \.lastError)
                return state.withLock { $0.lastError }
            }

            package func surface(_ error: SQLite.Sync.Engine.Error) {
                if case .cancelled = error { return }
                logger.error("SQLite CloudKit Failure: \(String(describing: error))")
                observationRegistrar.withMutation(of: self, keyPath: \.lastError) {
                    state.withLock { $0.lastError = error }
                }
            }

            package func launch() throws(Error) -> Task<Void, Never> {
                let launched = observationRegistrar.withMutation(of: self, keyPath: \.isRunning) {
                    state.withLock { state in
                        guard !state.engines.isRunning else { return false }
                        let (privateSyncEngine, sharedSyncEngine) = defaultSyncEngines(metadatabase, self)
                        state.engines = SQLite.Sync.Engine.Pair(
                            private: privateSyncEngine,
                            shared: sharedSyncEngine
                        )
                        return true
                    }
                }
                guard launched else { return Task {} }

                let previousRecordTypes = try metadatabase.read { db in
                    try RecordType.all.fetch.all(db)
                }
                let currentRecordTypes = try userDatabase.read { db in
                    let namesAndSchemas =
                        try SQLite.Schema
                        .where {
                            $0.type.eq("table")
                                && $0.table.in(registry.all.map { $0.base.primary.name })
                        }
                        .fetch.all(db)
                    var recordTypes: [RecordType] = []
                    for schema in namesAndSchemas {
                        guard let sql = schema.sql, let table = registry[schema.name]
                        else { continue }
                        func open<T>(
                            _: some SQLite.Sync.Table<T>,
                            _ db: borrowing SQLite.Connection
                        ) throws(Error) -> RecordType {
                            try SQLite.Sync.Engine.Error.lift {
                                try RecordType(
                                    tableName: schema.name,
                                    schema: sql,
                                    tableInfo: Set(
                                        SQLite.Pragma.Table.Info<T>
                                            .select {
                                                TableInfo.Columns(
                                                    defaultValue: $0.defaultValue,
                                                    isPrimaryKey: $0.isPrimaryKey,
                                                    name: $0.name,
                                                    isNotNull: $0.isNotNull,
                                                    type: $0.type
                                                )
                                            }
                                            .fetch.all(db)
                                    )
                                )
                            }
                        }
                        recordTypes.append(try open(table, db))
                    }
                    return recordTypes
                }
                let previousRecordTypeByTableName = Dictionary(
                    uniqueKeysWithValues: previousRecordTypes.map {
                        ($0.tableName, $0)
                    }
                )

                #if DEBUG && canImport(DeveloperToolsSupport)
                    if context == .preview {
                        let timer = Task { @Sendable [weak self, clock = clock] in
                            do throws(Error) {
                                while true {
                                    guard let self else { break }
                                    try await SQLite.Sync.Engine.Error.lift { try await clock.sleep(for: .seconds(1)) }
                                    try await sync()
                                }
                            } catch .cancelled {
                            } catch {
                                self?.surface(error)
                            }
                        }
                        let previous = state.withLock { state in
                            defer { state.previewTimer = timer }
                            return state.previewTimer
                        }
                        previous?.cancel()
                    }
                #endif
                let startTask = Task<Void, Never> {
                    do throws(Error) {
                        guard try await Error.lift({ try await container.accountStatus() }) == .available
                        else { return }
                        state.withLock { $0.engines.private }?.state.add(pendingDatabaseChanges: [.saveZone(defaultZone)])
                        try await enqueueUnconfirmedChanges()
                        try await setUp(previous: previousRecordTypeByTableName, current: currentRecordTypes)
                    } catch .cancelled {
                    } catch {
                        surface(error)
                    }
                }
                let previous = state.withLock { state in
                    defer { state.start = startTask }
                    return state.start
                }
                previous?.cancel()
                return startTask
            }

            public func fetch(
                _ options: CKSyncEngine.FetchChangesOptions = CKSyncEngine.FetchChangesOptions()
            ) async throws(Error) {
                await state.withLock { $0.start }?.value
                let (privateSyncEngine, sharedSyncEngine) = state.withLock {
                    ($0.engines.private, $0.engines.shared)
                }
                guard let privateSyncEngine, let sharedSyncEngine
                else { return }
                async let `private` = Error.result { try await privateSyncEngine.fetchChanges(options) }
                async let shared = Error.result { try await sharedSyncEngine.fetchChanges(options) }
                let results = await (`private`, shared)
                try results.0.get()
                try results.1.get()
            }

            public func send(
                _ options: CKSyncEngine.SendChangesOptions = CKSyncEngine.SendChangesOptions()
            ) async throws(Error) {
                await state.withLock { $0.start }?.value
                let (privateSyncEngine, sharedSyncEngine) = state.withLock {
                    ($0.engines.private, $0.engines.shared)
                }
                guard let privateSyncEngine, let sharedSyncEngine
                else { return }
                async let `private` = Error.result { try await privateSyncEngine.sendChanges(options) }
                async let shared = Error.result { try await sharedSyncEngine.sendChanges(options) }
                let results = await (`private`, shared)
                try results.0.get()
                try results.1.get()
            }

            package func send(
                on notification: Notification.Name,
                of center: NotificationCenter,
                during begin: @escaping @MainActor @Sendable () -> @MainActor @Sendable () -> Void = { {} }
            ) {
                let (posts, post) = AsyncStream.makeStream(of: Void.self)
                // SAFETY: the token is written once here, and NotificationCenter takes it from any thread.
                nonisolated(unsafe) let token = center.addObserver(forName: notification, object: nil, queue: nil) { _ in
                    post.yield()
                }
                let observation = Task { @MainActor [weak self] in
                    for await _ in posts {
                        let end = begin()
                        do throws(Error) {
                            try await self?.send()
                        } catch {
                            self?.surface(error)
                        }
                        end()
                    }
                }
                let previous = state.withLock { state in
                    defer {
                        state.observer = {
                            observation.cancel()
                            unsafe center.removeObserver(token)
                        }
                    }
                    return state.observer
                }
                previous?()
            }

            public func sync(
                fetchOptions: CKSyncEngine.FetchChangesOptions = CKSyncEngine.FetchChangesOptions(),
                sendOptions: CKSyncEngine.SendChangesOptions = CKSyncEngine.SendChangesOptions()
            ) async throws(Error) {
                try await send(sendOptions)
                try await fetch(fetchOptions)
            }

            private func enqueueUnconfirmedChanges() async throws(Error) {
                let tables = registry.all.map { $0.base.primary.name }
                let changes = try await metadatabase.read { db in
                    try SQLite.Sync.Change
                        .where { $0.recordType.in(tables) }
                        .fetch.all(db)
                }
                let engines = state.withLock { $0.engines }
                for (isPrivate, changes) in Dictionary(grouping: changes, by: { $0.ownerName == CKCurrentUserDefaultName }) {
                    let syncEngine = isPrivate ? engines.private : engines.shared
                    syncEngine?.state.add(pendingRecordZoneChanges: changes.map(\.pending))
                }
            }

            private func settle(
                saves: [CKRecord.ID] = [],
                deletions: [CKRecord.ID] = []
            ) async {
                guard !saves.isEmpty || !deletions.isEmpty else { return }
                let sent = state.withLock { state in
                    saves.compactMap { id in state.sent.removeValue(forKey: id).map { (id: id, revision: $0) } }
                }
                do throws(Error) {
                    try await userDatabase.write { db in
                        for (id, revision) in sent {
                            try SQLite.Sync.Change.find(id)
                                .where { !$0.isDeletion && $0.revision.eq(revision) }
                                .delete()
                                .execute(db)
                        }
                        for id in deletions {
                            try SQLite.Sync.Change.find(id).where(\.isDeletion).delete().execute(db)
                        }
                    }
                } catch {
                    surface(error)
                }
            }

            private func enqueueUnknownRecordsForCloudKit() async throws(Error) {
                try await userDatabase.write { db in
                    try $_isSynchronizingChanges.withValue(false) {
                        try SQLite.Sync.Metadata
                            .where { !$0.hasLastKnownServerRecord }
                            .update { $0.recordPrimaryKey = $0.recordPrimaryKey }
                            .execute(db)
                    }
                }
            }

            private func uploadRecordsToCloudKit<T>(
                table: some SQLite.Sync.Table<T>,
                db: borrowing SQLite.Connection
            ) throws(Error) {
                let held = SQLite.Sync.Metadata
                    .where { $0.recordType.eq(T.primary.name) && $0.hasLastKnownServerRecord }
                    .select(\.recordPrimaryKey)
                try SQLite.Sync.Engine.Error.lift {
                    try #sql(
                        """
                        UPDATE \(T.self) SET \(quote: T.primaryKey.name) = \(quote: T.primaryKey.name)
                        WHERE \(quote: T.primaryKey.name) NOT IN (\(held))
                        """
                    )
                    .execute(db)
                }
            }

            private func setUp(previous: [String: RecordType], current: [RecordType]) async throws(Error) {
                let changed = current.filter { previous[$0.tableName]?.schema != $0.schema }
                if !changed.isEmpty {
                    try await userDatabase.write { db throws(Error) in
                        let begun = try Error.lift {
                            try SQLite.Sync.Setup.where { $0.name.in(changed.map(\.tableName)) }.fetch.all(db)
                        }
                        let begunByName = Dictionary(uniqueKeysWithValues: begun.map { ($0.name, $0) })
                        let setups = changed.map { recordType in
                            let earlier = begunByName[recordType.tableName]
                            let columns = recordType.tableInfo.subtracting(previous[recordType.tableName]?.tableInfo ?? [])
                            return SQLite.Sync.Setup(
                                name: recordType.tableName,
                                added: earlier?.added ?? (previous[recordType.tableName] == nil),
                                changed: (earlier?.changed ?? []).union(columns.map(\.name)),
                                position: 0
                            )
                        }
                        try Error.lift {
                            try RecordType.upsert { changed.map { RecordType.Draft($0) } }.execute(db)
                            try SQLite.Sync.Setup.upsert { setups.map { SQLite.Sync.Setup.Draft($0) } }.execute(db)
                        }
                    }
                }
                let setups = try await metadatabase.read { db in try SQLite.Sync.Setup.all.fetch.all(db) }
                for setup in setups.sorted(by: { order[$0.name, default: .max] < order[$1.name, default: .max] }) {
                    guard let table = registry[setup.name]
                    else { continue }
                    func open<T>(_ table: some SQLite.Sync.Table<T>) async throws(Error) {
                        try await complete(setup, of: table)
                    }
                    try await open(table)
                }
            }

            private func complete<T>(_ setup: SQLite.Sync.Setup, of table: some SQLite.Sync.Table<T>) async throws(Error) {
                var position = setup.position
                while true {
                    let after = position
                    let page = try await metadatabase.read { db in
                        try SQLite.Sync.Metadata
                            .where { $0.recordType.eq(setup.name) && $0.rowid.gt(after) }
                            .order { $0.rowid }
                            .limit(Self.setupPage)
                            .select { ($0.rowid, $0._lastKnownServerRecordAllFields) }
                            .fetch.all(db)
                    }
                    guard let last = page.last?.0
                    else { break }
                    let assets = try await assets(of: page.compactMap(\.1), changed: setup.changed)
                    try await userDatabase.write { db throws(Error) in
                        var unapplied = SQLite.Sync.Metadata
                            .where { $0.recordType.eq(setup.name) && $0.rowid.gt(after) && $0.rowid.lte(last) }
                        if setup.added { unapplied = unapplied.where { !$0.unconfirmed } }
                        let records = try Error.lift { try unapplied.select(\._lastKnownServerRecordAllFields).fetch.all(db) }
                        for case .some(let record) in records {
                            try apply(record, to: table, changed: setup.changed, assets: assets, db: db)
                        }
                        try Error.lift {
                            try SQLite.Sync.Setup.where { $0.name.eq(setup.name) }.update { $0.position = last }.execute(db)
                        }
                    }
                    position = last
                }
                try await userDatabase.write { db throws(Error) in
                    if setup.added {
                        try Error.lift {
                            try $_isSynchronizingChanges.withValue(false) {
                                try uploadRecordsToCloudKit(table: table, db: db)
                            }
                        }
                    }
                    try Error.lift { try SQLite.Sync.Setup.where { $0.name.eq(setup.name) }.delete().execute(db) }
                }
            }

            private static let setupPage = 150

            private func assets(of records: [CKRecord], changed: Set<String>) async throws(Error) -> [CKRecord.ID: CKRecord] {
                let ids = records.filter { record in
                    record.allKeys().contains { changed.contains($0) && record[$0] is CKAsset }
                }
                .map(\.recordID)
                var fetched: [CKRecord.ID: CKRecord] = [:]
                for ids in Dictionary(grouping: ids, by: \.zoneID.ownerName).values {
                    guard let first = ids.first
                    else { continue }
                    let results: [CKRecord.ID: Result<CKRecord, any Swift.Error>]
                    do throws(Error) {
                        results = try await self.records(for: ids, in: container.database(for: first))
                    } catch {
                        guard case .cloudKit(let failure) = error, !failure.code.transient
                        else { throw error }
                        surface(error)
                        continue
                    }
                    for (id, result) in results {
                        switch result {
                        case .success(let record):
                            fetched[id] = record

                        case .failure(let error as CKError) where error.code == .unknownItem:
                            continue

                        case .failure(let error as CKError) where !error.code.transient:
                            surface(.cloudKit(error))

                        case .failure(let error):
                            throw Error(error)
                        }
                    }
                }
                return fetched
            }

            private func apply<T>(
                _ stored: CKRecord,
                to table: some SQLite.Sync.Table<T>,
                changed: Set<String>,
                assets: [CKRecord.ID: CKRecord],
                db: borrowing SQLite.Connection
            ) throws(Error) {
                var record = stored
                if changed.contains(where: { stored[$0] is CKAsset }) {
                    guard
                        let full = assets[stored.recordID],
                        full.recordChangeTag == stored.recordChangeTag,
                        full._recordChangeTag == stored._recordChangeTag
                    else { return }
                    record = full
                }
                let query: ISO.`9075`.Fragment
                do throws(Error) {
                    query = try updateQuery(
                        for: table,
                        record: record,
                        columnNames: T.Definition.writable.map(\.name),
                        changedColumnNames: changed
                    )
                } catch {
                    return surface(error)
                }
                guard !query.isEmpty
                else { return }
                let saved: Result<Void, ISO.`9075`.Error> = $_currentZoneID.withValue(record.recordID.zoneID) {
                    do throws(ISO.`9075`.Error) {
                        try #sql(query).execute(db)
                        return .success(())
                    } catch {
                        return .failure(error)
                    }
                }
                guard case .failure(let failure) = saved
                else { return }
                let error = Error(failure)
                if case .cancelled = error { throw error }
                try UnsyncedRecordID.keep(record, files: files, db: db)
                guard case .database(let database) = error, database.extendedCode == .constraint(.foreign)
                else { return surface(error) }
            }

            package func uninstall() async throws(Error) {
                try await userDatabase.write { db in
                    for table in registry.all.reversed() {
                        try table.base
                            .dropTriggers(defaultZone: defaultZone, privates: registry.privates, db: db)
                    }
                    for trigger in SQLite.Sync.Metadata.callbackTriggers(for: self).reversed() {
                        try trigger.drop().execute(db)
                    }
                }
                try await metadatabase.write { db in
                    let tables =
                        try SQLite.Schema
                        .where { $0.type.eq("table") }
                        .select(\.name)
                        .fetch.all(db)
                    for table in tables where !table.hasPrefix("sqlite_") {
                        try #sql("DROP TABLE \(quote: table)").execute(db)
                    }
                    try prepare(metadatabase: db)
                }
            }

            public func forget() async throws(Error) {
                stop()
                try await uninstall()
                try await userDatabase.write { db throws(Error) in try self.createTriggers(on: db) }
            }

            public func removeAll() async throws(Error) {
                stop()
                try await uninstall()
                do throws(Error) {
                    try await userDatabase.write { db in
                        for table in registry.all {
                            func open<T>(_: some SQLite.Sync.Table<T>, _ db: borrowing SQLite.Connection) {
                                do throws(Error) {
                                    try SQLite.Sync.Engine.Error.lift { try T.delete().execute(db) }
                                } catch {
                                    surface(error)
                                }
                            }
                            open(table, db)
                        }
                        try self.createTriggers(on: db)
                    }
                } catch {
                    surface(error)
                }
                try await start()
            }

            @DatabaseFunction("rulecodes_icloud_currentTime")
            func currentTime() -> Int64 {
                Int64(now().timeIntervalSince1970 * 1_000_000_000)
            }

            @DatabaseFunction(
                "rulecodes_icloud_didUpdate",
                as: ((
                    String,
                    String,
                    String,
                    String,
                    String,
                    SQLite.JSON.Representation<[String]>?
                ) -> Void).self
            )
            func didUpdate(
                recordName: String,
                zoneName: String,
                ownerName: String,
                oldZoneName: String,
                oldOwnerName: String,
                descendantRecordNames: [String]?
            ) {
                var oldChanges: [CKSyncEngine.PendingRecordZoneChange] = []
                var newChanges: [CKSyncEngine.PendingRecordZoneChange] = []

                let oldZoneID = CKRecordZone.ID(zoneName: oldZoneName, ownerName: oldOwnerName)
                let zoneID = CKRecordZone.ID(zoneName: zoneName, ownerName: ownerName)

                if oldZoneID != zoneID {
                    oldChanges.append(.deleteRecord(CKRecord.ID(recordName: recordName, zoneID: oldZoneID)))
                    for descendantRecordName in descendantRecordNames ?? [] {
                        oldChanges.append(
                            .deleteRecord(CKRecord.ID(recordName: descendantRecordName, zoneID: oldZoneID))
                        )
                    }
                    newChanges.append(.saveRecord(CKRecord.ID(recordName: recordName, zoneID: zoneID)))
                    for descendantRecordName in descendantRecordNames ?? [] {
                        newChanges.append(
                            .saveRecord(CKRecord.ID(recordName: descendantRecordName, zoneID: zoneID))
                        )
                    }
                } else {
                    newChanges.append(
                        .saveRecord(CKRecord.ID(recordName: recordName, zoneID: zoneID))
                    )
                }

                collect(oldChanges + newChanges)
            }

            @DatabaseFunction(
                "rulecodes_icloud_didDelete",
                as: ((String, SQLite.Sync.Archive.System<CKRecord>?, SQLite.Sync.Archive.System<CKShare>?)
                    -> Void).self
            )
            func didDelete(recordName: String, record: CKRecord?, share: CKShare?) {
                let zoneID = record?.recordID.zoneID ?? defaultZone.zoneID
                var changes: [CKSyncEngine.PendingRecordZoneChange] = [
                    .deleteRecord(
                        CKRecord.ID(
                            recordName: recordName,
                            zoneID: zoneID
                        )
                    )
                ]
                if let share {
                    changes.append(.deleteRecord(share.recordID))
                }
                collect(changes)
            }

            private func collect(_ changes: [CKSyncEngine.PendingRecordZoneChange]) {
                state.withLock { state in
                    guard state.engines.isRunning else { return }
                    for change in changes {
                        if let id = change.id { state.collected.insert(id) }
                    }
                }
            }

            private func hand(over db: borrowing SQLite.Connection) {
                let (collected, engines) = state.withLock { state in
                    defer { state.collected = [] }
                    return (state.collected, state.running)
                }
                guard !collected.isEmpty, let engines else { return }
                let names = Set(collected.map(\.recordName)).sorted()
                let changes: [SQLite.Sync.Change]
                do throws(Error) {
                    changes = try Error.lift {
                        try SQLite.Sync.Change
                            .where { $0.recordName.in(#bind(names, as: SQLite.JSON.Representation<[String]>.self).json(each: .root).select(\.value)) }
                            .fetch.all(db)
                    }
                } catch {
                    return surface(error)
                }
                var added: (private: [CKSyncEngine.PendingRecordZoneChange], shared: [CKSyncEngine.PendingRecordZoneChange]) = ([], [])
                var removed: (private: [CKSyncEngine.PendingRecordZoneChange], shared: [CKSyncEngine.PendingRecordZoneChange]) = ([], [])
                for change in changes {
                    let pending = change.pending
                    guard let id = pending.id, collected.contains(id) else { continue }
                    let opposite: CKSyncEngine.PendingRecordZoneChange = change.isDeletion ? .saveRecord(id) : .deleteRecord(id)
                    if change.ownerName == CKCurrentUserDefaultName {
                        added.private.append(pending)
                        removed.private.append(opposite)
                    } else {
                        added.shared.append(pending)
                        removed.shared.append(opposite)
                    }
                }
                if !added.private.isEmpty {
                    engines.private?.state.remove(pendingRecordZoneChanges: removed.private)
                    engines.private?.state.add(pendingRecordZoneChanges: added.private)
                }
                if !added.shared.isEmpty {
                    engines.shared?.state.remove(pendingRecordZoneChanges: removed.shared)
                    engines.shared?.state.add(pendingRecordZoneChanges: added.shared)
                }
            }

            package func accept(_ metadata: ShareMetadata) async throws(Error) {
                guard let rootRecordID = metadata.hierarchicalRootRecordID
                else { preconditionFailure("Attempting to share without root record information.") }
                let container = type(of: container).container(identifier: metadata.containerIdentifier)
                _ = try await retrying { () async throws(Error) in try await container.accept(metadata) }
                try await SQLite.Sync.Engine.Error.lift {
                    try await state.withLock { $0.engines.shared }?.fetchChanges(
                        CKSyncEngine.FetchChangesOptions(
                            scope: .zoneIDs([rootRecordID.zoneID]),
                            operationGroup: nil
                        )
                    )
                }
            }

            @DatabaseFunction("rulecodes_icloud_syncEngineIsSynchronizingChanges")
            public static var isSynchronizing: Bool {
                precondition(
                    !_isCreatingTemporaryTrigger,
                    """
                    Invoked 'SQLite.Sync.Engine.isSynchronizing' at trigger creation, which is unexpected. Use \
                    'SQLite.Sync.Engine.$isSynchronizing' to invoke at trigger execution, instead.
                    """
                )
                return _isSynchronizingChanges
            }

            private func count(
                _ activity: WritableKeyPath<SQLite.Sync.Engine.State, Int>,
                of keyPath: KeyPath<SQLite.Sync.Engine, Bool>,
                by change: Int
            ) {
                observationRegistrar.withMutation(of: self, keyPath: keyPath) {
                    state.withLock { $0[keyPath: activity] += change }
                }
            }
        }

        extension SQL.Keyed.Table {
            fileprivate static func createTriggers(
                foreignKeysByTableName: [String: [ForeignKey]],
                defaultZone: CKRecordZone,
                privates: Set<String>,
                db: borrowing SQLite.Connection
            ) throws(SQLite.Sync.Engine.Error) {
                let parentForeignKey =
                    foreignKeysByTableName[primary.name]?.count == 1
                    ? foreignKeysByTableName[primary.name]?.first
                    : nil

                for trigger in metadataTriggers(
                    parentForeignKey: parentForeignKey,
                    defaultZone: defaultZone,
                    privates: privates
                ) {
                    try SQLite.Sync.Engine.Error.lift { try trigger.execute(db) }
                }
            }

            fileprivate static func dropTriggers(
                defaultZone: CKRecordZone,
                privates: Set<String>,
                db: borrowing SQLite.Connection
            ) throws(SQLite.Sync.Engine.Error) {
                for trigger in metadataTriggers(
                    parentForeignKey: nil,
                    defaultZone: defaultZone,
                    privates: privates
                )
                .reversed() {
                    try SQLite.Sync.Engine.Error.lift { try trigger.drop().execute(db) }
                }
            }
        }

        extension SQLite.Sync.Engine: CKSyncEngineDelegate {
            public func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
                guard let event = event.local
                else { return surface(.unrecognizedEvent(event)) }
                await handleEvent(event, syncEngine: syncEngine)
            }

            package func handleEvent(_ event: Event, syncEngine: some SyncEngineProtocol) async {
                await withTaskCancellationShield {
                    await handle(event, syncEngine: syncEngine)
                }
            }

            private func handle(_ event: Event, syncEngine: some SyncEngineProtocol) async {
                #if DEBUG
                    logger.log(event, syncEngine: syncEngine)
                #endif

                switch event {
                case .accountChange(let changeType):
                    await handleAccountChange(changeType: changeType, syncEngine: syncEngine)

                case .stateUpdate(let stateSerialization):
                    await handleStateUpdate(stateSerialization: stateSerialization, syncEngine: syncEngine)

                case .fetchedDatabaseChanges(let modifications, let deletions):
                    await handleFetchedDatabaseChanges(
                        modifications: modifications,
                        deletions: deletions,
                        syncEngine: syncEngine
                    )

                case .sentDatabaseChanges:
                    break

                case .fetchedRecordZoneChanges(let modifications, let deletions):
                    await handleFetchedRecordZoneChanges(
                        modifications: modifications,
                        deletions: deletions,
                        syncEngine: syncEngine
                    )

                case .sentRecordZoneChanges(
                    let savedRecords,
                    let failedRecordSaves,
                    let deletedRecordIDs,
                    let failedRecordDeletes
                ):
                    await handleSentRecordZoneChanges(
                        savedRecords: savedRecords,
                        failedRecordSaves: failedRecordSaves,
                        deletedRecordIDs: deletedRecordIDs,
                        failedRecordDeletes: failedRecordDeletes,
                        syncEngine: syncEngine
                    )

                case .willFetchRecordZoneChanges:
                    await MainActor.run {
                        count(\.fetching, of: \.isFetchingChanges, by: 1)
                    }

                case .didFetchRecordZoneChanges:
                    await MainActor.run {
                        count(\.fetching, of: \.isFetchingChanges, by: -1)
                    }

                case .willFetchChanges:
                    await MainActor.run {
                        count(\.fetching, of: \.isFetchingChanges, by: 1)
                    }

                case .didFetchChanges:
                    await MainActor.run {
                        count(\.fetching, of: \.isFetchingChanges, by: -1)
                    }

                case .willSendChanges:
                    await MainActor.run {
                        count(\.sending, of: \.isSendingChanges, by: 1)
                    }

                case .didSendChanges:
                    await MainActor.run {
                        count(\.sending, of: \.isSendingChanges, by: -1)
                    }
                    resend(syncEngine)

                @unknown default:
                    break
                }
            }

            public func nextRecordZoneChangeBatch(
                _ context: CKSyncEngine.SendChangesContext,
                syncEngine: CKSyncEngine
            ) async -> CKSyncEngine.RecordZoneChangeBatch? {
                await nextRecordZoneChangeBatch(
                    reason: context.reason,
                    syncEngine: syncEngine,
                    options: context.options
                )
            }

            package func nextRecordZoneChangeBatch(
                reason: CKSyncEngine.SyncReason = .scheduled,
                syncEngine: some SyncEngineProtocol,
                options: CKSyncEngine.SendChangesOptions = CKSyncEngine.SendChangesOptions(scope: .all)
            ) async -> CKSyncEngine.RecordZoneChangeBatch? {
                var changes = await pendingRecordZoneChanges(options: options, syncEngine: syncEngine)
                guard !changes.isEmpty
                else { return nil }

                changes.sort { lhs, rhs in
                    switch (lhs, rhs) {
                    case (.saveRecord(let lhs), .saveRecord(let rhs)):
                        guard
                            let lhsRecordType = lhs.tableName,
                            let lhsIndex = order[lhsRecordType],
                            let rhsRecordType = rhs.tableName,
                            let rhsIndex = order[rhsRecordType]
                        else { return true }
                        return lhsIndex < rhsIndex

                    case (.deleteRecord(let lhs), .deleteRecord(let rhs)):
                        guard
                            let lhsRecordType = lhs.tableName,
                            let lhsIndex = order[lhsRecordType],
                            let rhsRecordType = rhs.tableName,
                            let rhsIndex = order[rhsRecordType]
                        else { return true }
                        return lhsIndex > rhsIndex

                    case (.saveRecord, .deleteRecord):
                        return false

                    case (.deleteRecord, .saveRecord):
                        return true

                    default:
                        return true
                    }
                }

                #if DEBUG
                    // SAFETY: the batch logs from a synchronous record provider that may run on any thread; no await inside.
                    let state = Mutex(NextRecordZoneChangeBatchLoggingState())
                    defer {
                        let state = state.withLock { $0 }
                        if let tabularDescription = state.tabularDescription {
                            logger.debug(
                                """
                                SQLite (\(syncEngine.database.databaseScope.label).db) \
                                nextRecordZoneChangeBatch: \(reason)
                                  \(tabularDescription)
                                """
                            )
                        }
                    }
                #endif

                return await syncEngine.recordZoneChangeBatch(pendingChanges: changes) { recordID in
                    let metadataAndAllFields: (SQLite.Sync.Metadata, CKRecord?)?
                    let revision: Int64?
                    let unread: Set<String>
                    do throws(Error) {
                        (metadataAndAllFields, revision, unread) = try await metadatabase.read { db in
                            (
                                try SQLite.Sync.Metadata
                                    .find(recordID)
                                    .select { ($0, $0._lastKnownServerRecordAllFields) }
                                    .fetch.one(db),
                                try SQLite.Sync.Change.find(recordID).select(\.revision).fetch.one(db),
                                try Set(UnreadAsset.find(recordID).select(\.key).fetch.all(db))
                            )
                        }
                    } catch {
                        surface(error)
                        return nil
                    }
                    guard let (metadata, allFields) = metadataAndAllFields
                    else {
                        self.state.withLock { $0.sent[recordID] = revision }
                        syncEngine.state.remove(pendingRecordZoneChanges: [.saveRecord(recordID)])
                        await settle(saves: [recordID])
                        return nil
                    }

                    var missingTable: CKRecord.ID?
                    var missingRecord: CKRecord.ID?
                    var sentRecord: CKRecord.ID?
                    #if DEBUG
                        defer {
                            state.withLock { [missingTable, missingRecord, sentRecord] in
                                if let missingTable {
                                    $0.events.append("⚠️ Missing table")
                                    $0.recordTypes.append(metadata.recordType)
                                    $0.recordNames.append(missingTable.recordName)
                                }
                                if let missingRecord {
                                    $0.events.append("⚠️ Missing record")
                                    $0.recordTypes.append(metadata.recordType)
                                    $0.recordNames.append(missingRecord.recordName)
                                }
                                if let sentRecord {
                                    $0.events.append("➡️ Sending")
                                    $0.recordTypes.append(metadata.recordType)
                                    $0.recordNames.append(sentRecord.recordName)
                                }
                            }
                        }
                    #endif

                    guard let table = registry[metadata.recordType]
                    else {
                        syncEngine.state.remove(pendingRecordZoneChanges: [.saveRecord(recordID)])
                        missingTable = recordID
                        return nil
                    }
                    func open<T>(_: some SQLite.Sync.Table<T>) async -> CKRecord? {
                        // SAFETY: the read's closure is the only writer, and it finishes before `row` is read.
                        nonisolated(unsafe) var row: T.QueryOutput?
                        do throws(Error) {
                            try await userDatabase.read { db in
                                unsafe row =
                                    try T
                                    .unscoped
                                    .where {
                                        #sql("\($0.primaryKey) = \(bind: metadata.recordPrimaryKey)")
                                    }
                                    .fetch.one(db)
                            }
                        } catch {
                            surface(error)
                            return nil
                        }
                        let fieldTimes: [String: Int64]
                        do throws(Error) {
                            fieldTimes = try await metadatabase.read { db in
                                try Self.fieldTimes(recordID, db: db)
                            }
                        } catch {
                            surface(error)
                            return nil
                        }
                        self.state.withLock { $0.sent[recordID] = revision }
                        guard let row = unsafe row
                        else {
                            syncEngine.state.remove(pendingRecordZoneChanges: [.saveRecord(recordID)])
                            await settle(saves: [recordID])
                            missingRecord = recordID
                            return nil
                        }

                        let record =
                            allFields
                            ?? CKRecord(
                                recordType: metadata.recordType,
                                recordID: recordID
                            )
                        if let parentRecordName = metadata.parentRecordName,
                            !registry.privates.contains(metadata.recordType)
                        {
                            record.parent = CKRecord.Reference(
                                recordID: CKRecord.ID(
                                    recordName: parentRecordName,
                                    zoneID: recordID.zoneID
                                ),
                                action: .none
                            )
                        } else {
                            record.parent = nil
                        }

                        let values = T(output: row)
                        do throws(Error) {
                            let modified = Time.Instant.Offset<Time.Epoch.Unix, Time.Nanosecond>(metadata.userModificationTime)
                            try record.update(
                                with: values,
                                userModificationTime: try Error.lift { () throws(Time.Instant.Error) in try modified.value },
                                fieldTimes: fieldTimes,
                                files: files,
                                unread: unread
                            )
                        } catch {
                            surface(error)
                        }
                        let filled = values.writableBindings
                            .filter { column in
                                guard case .null = column.binding else { return unread.contains(column.name) }
                                return false
                            }
                            .map(\.name)
                        if !filled.isEmpty {
                            do throws(Error) {
                                try await userDatabase.write { db in
                                    for field in filled {
                                        try UnreadAsset.find(recordID, field: field).delete().execute(db)
                                    }
                                }
                            } catch {
                                surface(error)
                            }
                        }
                        await refreshLastKnownServerRecord(record)
                        sentRecord = recordID
                        return record
                    }
                    return await open(table)
                }
            }

            private func pendingRecordZoneChanges(
                options: CKSyncEngine.SendChangesOptions,
                syncEngine: some SyncEngineProtocol
            ) async -> [CKSyncEngine.PendingRecordZoneChange] {
                var changes = syncEngine.state.pendingRecordZoneChanges.filter(options.scope.contains)
                guard !changes.isEmpty
                else { return [] }

                let deletedRecordIDs: [CKRecord.ID] = changes.compactMap {
                    switch $0 {
                    case .saveRecord:
                        return nil

                    case .deleteRecord(let recordID):
                        return recordID

                    @unknown default:
                        return nil
                    }
                }

                if syncEngine.database.databaseScope == .shared {
                    var (sharesToDelete, recordsWithRoot): ([CKShare?], [(lastKnownServerRecord: CKRecord?, rootLastKnownServerRecord: CKRecord?)]) =
                        ([], [])
                    if !deletedRecordIDs.isEmpty {
                        do throws(Error) {
                            (sharesToDelete, recordsWithRoot) = try await metadatabase.read { db in
                                let sharesToDelete =
                                    try SQLite.Sync.Metadata
                                    .find(all: deletedRecordIDs)
                                    .where(\.isShared)
                                    .select(\.share)
                                    .fetch.all(db)

                                let recordsWithRoot =
                                    try SQL.With {
                                        SQLite.Sync.Metadata
                                            .find(all: deletedRecordIDs)
                                            .where { $0.parentRecordName.is(nil) }
                                            .select {
                                                SQLite.Sync.Metadata.Rooted.Columns(
                                                    parentRecordName: $0.parentRecordName,
                                                    recordName: $0.recordName,
                                                    lastKnownServerRecord: $0.lastKnownServerRecord,
                                                    rootRecordName: $0.recordName,
                                                    rootLastKnownServerRecord: $0.lastKnownServerRecord
                                                )
                                            }
                                            .union(
                                                .all,
                                                SQLite.Sync.Metadata
                                                    .join(SQLite.Sync.Metadata.Rooted.all) { $1.recordName.is($0.parentRecordName) }
                                                    .select { metadata, tree in
                                                        SQLite.Sync.Metadata.Rooted.Columns(
                                                            parentRecordName: metadata.parentRecordName,
                                                            recordName: metadata.recordName,
                                                            lastKnownServerRecord: metadata.lastKnownServerRecord,
                                                            rootRecordName: tree.rootRecordName,
                                                            rootLastKnownServerRecord: tree.rootLastKnownServerRecord
                                                        )
                                                    }
                                            )
                                    } query: {
                                        SQLite.Sync.Metadata.Rooted
                                            .select { ($0.lastKnownServerRecord, $0.rootLastKnownServerRecord) }
                                    }
                                    .fetch.all(db)

                                return (sharesToDelete, recordsWithRoot)
                            }
                        } catch {
                            surface(error)
                        }
                    }

                    let shareRecordIDsToDelete = sharesToDelete.compactMap(\.?.recordID)

                    var kept: [CKRecord.ID] = []
                    for recordWithRoot in recordsWithRoot {
                        guard
                            let lastKnownServerRecord = recordWithRoot.lastKnownServerRecord,
                            let rootLastKnownServerRecord = recordWithRoot.rootLastKnownServerRecord
                        else { continue }
                        guard let rootShareRecordID = rootLastKnownServerRecord.share?.recordID
                        else { continue }
                        guard shareRecordIDsToDelete.contains(rootShareRecordID)
                        else { continue }
                        changes.removeAll(where: { $0 == .deleteRecord(lastKnownServerRecord.recordID) })
                        syncEngine.state.remove(
                            pendingRecordZoneChanges: [.deleteRecord(lastKnownServerRecord.recordID)]
                        )
                        kept.append(lastKnownServerRecord.recordID)
                    }
                    await settle(deletions: kept)
                }

                if !deletedRecordIDs.isEmpty {
                    do throws(Error) {
                        try await userDatabase.write { db in
                            try SQLite.Sync.Metadata
                                .find(all: deletedRecordIDs)
                                .where(\._isDeleted)
                                .delete()
                                .execute(db)
                        }
                    } catch {
                        surface(error)
                    }
                }

                return changes
            }

            package func handleAccountChange(
                changeType: CKSyncEngine.Event.AccountChange.ChangeType,
                syncEngine: some SyncEngineProtocol
            ) async {
                guard syncEngine === state.withLock({ $0.engines.private })
                else { return }

                switch changeType {
                case .signIn:
                    syncEngine.state.add(pendingDatabaseChanges: [.saveZone(defaultZone)])
                    do throws(Error) {
                        try await enqueueUnknownRecordsForCloudKit()
                    } catch {
                        surface(error)
                    }
                    await delegate.account(changed: changeType, in: Local(engine: self))

                case .signOut, .switchAccounts:
                    await delegate.account(changed: changeType, in: Local(engine: self))

                @unknown default:
                    break
                }
            }

            package func handleStateUpdate(
                stateSerialization: CKSyncEngine.State.Serialization,
                syncEngine: some SyncEngineProtocol
            ) async {
                do throws(Error) {
                    let state = State.Serialization.Draft(
                        scope: syncEngine.database.databaseScope,
                        data: try State.Serialization.Encoded(stateSerialization)
                    )
                    try await userDatabase.write { db in
                        try State.Serialization.upsert { state }.execute(db)
                    }
                } catch {
                    surface(error)
                }
            }

            package func handleFetchedDatabaseChanges(
                modifications: [CKRecordZone.ID],
                deletions: [(zoneID: CKRecordZone.ID, reason: CKDatabase.DatabaseChange.Deletion.Reason)],
                syncEngine: some SyncEngineProtocol
            ) async {
                let defaultZoneDeleted: Bool
                do throws(Error) {
                    defaultZoneDeleted = try await userDatabase.write { db in
                        var defaultZoneDeleted = false
                        for (zoneID, reason) in deletions {
                            switch reason {
                            case .deleted, .purged:
                                try deleteRecords(in: zoneID, db: db)
                                if zoneID == self.defaultZone.zoneID {
                                    defaultZoneDeleted = true
                                }

                            case .encryptedDataReset:
                                try uploadRecords(in: zoneID, db: db)

                            @unknown default:
                                surface(.unknownDeletionReason(reason))
                            }
                        }
                        return defaultZoneDeleted
                    }
                } catch {
                    surface(error)
                    defaultZoneDeleted = false
                }
                if defaultZoneDeleted {
                    syncEngine.state.add(pendingDatabaseChanges: [.saveZone(self.defaultZone)])
                }
                @Sendable
                func deleteRecords(in zoneID: CKRecordZone.ID, db: borrowing SQLite.Connection) throws(Error) {
                    try SQLite.Sync.Engine.Error.lift {
                        try UnsyncedRecordID
                            .where { $0.zoneName.eq(zoneID.zoneName) && $0.ownerName.eq(zoneID.ownerName) }
                            .delete()
                            .execute(db)
                    }
                    let recordTypes = Dictionary(
                        grouping:
                            try SQLite.Sync.Engine.Error.lift {
                                try SQLite.Sync.Metadata
                                    .where { $0.zoneName.eq(zoneID.zoneName) && $0.ownerName.eq(zoneID.ownerName) }
                                    .select { ($0.recordType, $0.recordPrimaryKey) }
                                    .fetch.all(db)
                            },
                        by: \.0
                    )
                    .mapValues {
                        $0.map(\.1)
                    }
                    for (recordType, primaryKeys) in recordTypes {
                        guard let table = registry[recordType]
                        else { continue }
                        func open<T: SQL.Keyed.Table>(
                            _: some SQLite.Sync.Table<T>,
                            _ db: borrowing SQLite.Connection
                        ) {
                            do throws(Error) {
                                try SQLite.Sync.Engine.Error.lift { try T.unscoped.where { #sql("\($0.primaryKey)").in(primaryKeys) }.delete().execute(db) }
                            } catch {
                                surface(error)
                            }
                        }
                        open(table, db)
                    }
                }
                @Sendable
                func uploadRecords(in zoneID: CKRecordZone.ID, db: borrowing SQLite.Connection) throws(Error) {
                    let recordTypes = Set(
                        try SQLite.Sync.Engine.Error.lift {
                            try SQLite.Sync.Metadata
                                .where(\.hasLastKnownServerRecord)
                                .select(\.lastKnownServerRecord)
                                .fetch.all(db)
                                .compactMap { $0?.recordID.zoneID == zoneID ? $0?.recordType : nil }
                        }
                    )
                    var pendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange] = []
                    for recordType in recordTypes {
                        guard let table = registry[recordType]
                        else { continue }
                        func open<T>(_: some SQLite.Sync.Table<T>, _ db: borrowing SQLite.Connection) {
                            do throws(Error) {
                                pendingRecordZoneChanges.append(
                                    contentsOf: try SQLite.Sync.Engine.Error.lift {
                                        try T.unscoped.select(\._recordName).fetch.all(db).map {
                                            .saveRecord(CKRecord.ID(recordName: $0, zoneID: zoneID))
                                        }
                                    }
                                )
                            } catch {
                                surface(error)
                            }
                        }
                        open(table, db)
                    }
                    syncEngine.state.add(pendingRecordZoneChanges: pendingRecordZoneChanges)
                }
            }

            package func handleFetchedRecordZoneChanges(
                modifications: [CKRecord] = [],
                deletions: [(recordID: CKRecord.ID, recordType: CKRecord.RecordType)] = [],
                syncEngine: some SyncEngineProtocol
            ) async {
                var deletions = deletions
                do throws(Error) {
                    let kept = try await userDatabase.write { db in
                        try UnappliedDeletion.all.fetch.all(db)
                    }
                    let delivered = Set(deletions.map(\.recordID))
                    deletions += kept.compactMap { deletion in
                        delivered.contains(deletion.id) ? nil : (deletion.id, deletion.recordType)
                    }
                } catch {
                    surface(error)
                }
                func keep(_ recordIDs: [CKRecord.ID], recordType: String) async {
                    do throws(Error) {
                        try await userDatabase.write { db in
                            for recordID in recordIDs {
                                try UnappliedDeletion.insert {
                                    UnappliedDeletion(recordID: recordID, recordType: recordType)
                                } onConflictDoUpdate: { _ in
                                }
                                .execute(db)
                            }
                        }
                    } catch {
                        surface(error)
                    }
                }
                func settle(_ recordIDs: [CKRecord.ID]) async {
                    do throws(Error) {
                        try await userDatabase.write { db in
                            try UnappliedDeletion.find(all: recordIDs).delete().execute(db)
                        }
                    } catch {
                        surface(error)
                    }
                }
                let sortedDeletions = deletions.sorted { lhs, rhs in
                    topologicallyAscending(
                        lhsTableName: lhs.recordType,
                        rhsTableName: rhs.recordType,
                        rootFirst: false
                    )
                }
                var deletedRecordIDsByRecordType: [(recordType: String, recordIDs: [CKRecord.ID])] = []
                var positionByRecordType: [String: Int] = [:]
                for deletion in sortedDeletions {
                    if let position = positionByRecordType[deletion.recordType] {
                        deletedRecordIDsByRecordType[position].recordIDs.append(deletion.recordID)
                    } else {
                        positionByRecordType[deletion.recordType] = deletedRecordIDsByRecordType.count
                        deletedRecordIDsByRecordType.append((deletion.recordType, [deletion.recordID]))
                    }
                }
                for (recordType, recordIDs) in deletedRecordIDsByRecordType {
                    if let table = registry[recordType] {
                        func open<T>(_: some SQLite.Sync.Table<T>) async {
                            do throws(Error) {
                                try await userDatabase.write { db in
                                    try T
                                        .unscoped
                                        .where {
                                            #sql("\($0.primaryKey)").in(
                                                SQLite.Sync.Metadata.find(all: recordIDs)
                                                    .select(\.recordPrimaryKey)
                                            )
                                        }
                                        .delete()
                                        .execute(db)

                                    try UnsyncedRecordID
                                        .find(all: recordIDs)
                                        .delete()
                                        .execute(db)

                                    try UnappliedDeletion
                                        .find(all: recordIDs)
                                        .delete()
                                        .execute(db)
                                }
                            } catch {
                                surface(error)
                                await keep(recordIDs, recordType: recordType)
                            }
                        }
                        await open(table)
                    } else if recordType == CKRecord.SystemType.share {
                        do throws(Error) {
                            try await deleteShares(shareRecordIDs: recordIDs)
                            await settle(recordIDs)
                        } catch {
                            surface(error)
                            await keep(recordIDs, recordType: recordType)
                        }
                    } else {
                        do throws(Error) {
                            try await userDatabase.write { db in
                                try SQLite.Sync.Metadata
                                    .find(all: recordIDs)
                                    .delete()
                                    .execute(db)
                                try UnappliedDeletion
                                    .find(all: recordIDs)
                                    .delete()
                                    .execute(db)
                            }
                        } catch {
                            surface(error)
                            await keep(recordIDs, recordType: recordType)
                        }
                    }
                }

                var unsyncedRecords: [CKRecord] = []
                do throws(Error) {
                    let waiting = try await userDatabase.write { db in
                        try UnsyncedRecordID.all.fetch.all(db)
                    }
                    let modificationRecordIDs = Set(modifications.map(\.recordID))
                    var superseded: Set<CKRecord.ID> = []
                    var unsyncedRecordIDs: Set<CKRecord.ID> = []
                    for unsynced in waiting {
                        let recordID = CKRecord.ID(unsyncedRecordID: unsynced)
                        if modificationRecordIDs.contains(recordID) {
                            superseded.insert(recordID)
                        } else if let record = unsynced.restored(files: files) {
                            unsyncedRecords.append(record)
                        } else {
                            unsyncedRecordIDs.insert(recordID)
                        }
                    }
                    if !superseded.isEmpty {
                        try await userDatabase.write { db in
                            try UnsyncedRecordID
                                .find(all: superseded)
                                .delete()
                                .execute(db)
                        }
                    }
                    let orderedUnsyncedRecordIDs = unsyncedRecordIDs.sorted {
                        topologicallyAscending(
                            lhsTableName: $0.tableName,
                            rhsTableName: $1.tableName,
                            rootFirst: true
                        )
                    }
                    for (recordID, result) in try await records(for: orderedUnsyncedRecordIDs, in: syncEngine.database) {
                        switch result {
                        case .success(let record):
                            unsyncedRecords.append(record)

                        case .failure(let error as CKError) where error.code == .unknownItem:
                            try await userDatabase.write { db in
                                try UnsyncedRecordID.find(recordID).delete().execute(db)
                            }

                        case .failure:
                            continue
                        }
                    }
                } catch {
                    surface(error)
                }

                let modifications = (modifications + unsyncedRecords).sorted { lhs, rhs in
                    topologicallyAscending(
                        lhsTableName: lhs.recordType,
                        rhsTableName: rhs.recordType,
                        rootFirst: true
                    )
                }

                var shares: [CKShare] = []
                var shareRecordIDs: Set<CKRecord.ID> = []
                do throws(Error) {
                    (shares, shareRecordIDs) = try await userDatabase.write { db in
                        var shares: [CKShare] = []
                        var shareRecordIDs: Set<CKRecord.ID> = []
                        for record in modifications {
                            if let share = record as? CKShare {
                                shares.append(share)
                            } else {
                                upsertFromServerRecord(record, db: db)
                                if let shareReference = record.share {
                                    shareRecordIDs.insert(shareReference.recordID)
                                }
                            }
                        }
                        return (shares, shareRecordIDs)
                    }
                } catch {
                    surface(error)
                    do throws(Error) {
                        try await userDatabase.write { db throws(Error) in
                            for record in modifications {
                                if record is CKShare {
                                    try Error.lift {
                                        try UnsyncedRecordID.insert {
                                            UnsyncedRecordID(recordID: record.recordID)
                                        } onConflictDoUpdate: { _ in
                                        }
                                        .execute(db)
                                    }
                                } else {
                                    try UnsyncedRecordID.keep(record, files: files, db: db)
                                }
                            }
                        }
                    } catch {
                        surface(error)
                    }
                }

                shareRecordIDs.subtract(shares.map(\.recordID))
                do throws(Error) {
                    let results = try await records(for: Array(shareRecordIDs), in: syncEngine.database)
                    shares += results.values.compactMap { result -> CKShare? in
                        guard case .success(let record) = result else { return nil }
                        return record as? CKShare
                    }
                } catch {
                    surface(error)
                }

                await withTaskGroup(of: Void.self) { [shares] group in
                    for share in shares {
                        group.addTask {
                            do throws(Error) {
                                try await self.cacheShare(share)
                            } catch {
                                self.surface(error)
                            }
                        }
                    }
                }
            }

            private func topologicallyAscending(
                lhsTableName: String?,
                rhsTableName: String?,
                rootFirst: Bool
            ) -> Bool {
                switch (lhsTableName, rhsTableName) {
                case (nil, nil), (nil, _):
                    return false

                case (_, nil):
                    return true

                case (.some(let lhs), .some(let rhs)):
                    let lhsIndex = order[lhs] ?? (rootFirst ? .max : .min)
                    let rhsIndex = order[rhs] ?? (rootFirst ? .max : .min)
                    guard lhsIndex != rhsIndex
                    else {
                        return lhs < rhs
                    }
                    return rootFirst ? lhsIndex < rhsIndex : lhsIndex > rhsIndex
                }
            }

            package func handleSentRecordZoneChanges(
                savedRecords: [CKRecord] = [],
                failedRecordSaves: [(record: CKRecord, error: CKError)] = [],
                deletedRecordIDs: [CKRecord.ID] = [],
                failedRecordDeletes: [CKRecord.ID: CKError] = [:],
                syncEngine: some SyncEngineProtocol
            ) async {
                for savedRecord in savedRecords {
                    await refreshLastKnownServerRecord(savedRecord)
                }
                await settle(
                    saves: savedRecords.map(\.recordID),
                    deletions: deletedRecordIDs
                        + failedRecordDeletes.compactMap { id, error in
                            switch error.code {
                            case .unknownItem, .referenceViolation, .permissionFailure: id
                            default: nil
                            }
                        }
                )

                var newPendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange] = []
                var newPendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange] = []
                defer {
                    syncEngine.state.add(pendingDatabaseChanges: newPendingDatabaseChanges)
                    syncEngine.state.add(pendingRecordZoneChanges: newPendingRecordZoneChanges)
                }
                for (failedRecord, error) in failedRecordSaves {
                    func clearServerRecord() async {
                        do throws(Error) {
                            try await userDatabase.write { db in
                                try SQLite.Sync.Metadata
                                    .find(failedRecord.recordID)
                                    .update { $0.setLastKnownServerRecord(nil) }
                                    .execute(db)
                            }
                        } catch {
                            surface(error)
                        }
                    }

                    switch error.code {
                    case .serverRecordChanged:
                        guard let serverRecord = error.serverRecord else { continue }
                        await upsertFromServerRecord(serverRecord)
                        newPendingRecordZoneChanges.append(.saveRecord(failedRecord.recordID))

                    case .zoneNotFound:
                        let zone = CKRecordZone(zoneID: failedRecord.recordID.zoneID)
                        newPendingDatabaseChanges.append(.saveZone(zone))
                        newPendingRecordZoneChanges.append(.saveRecord(failedRecord.recordID))
                        await clearServerRecord()

                    case .unknownItem:
                        newPendingRecordZoneChanges.append(.saveRecord(failedRecord.recordID))
                        await clearServerRecord()

                    case .serverRejectedRequest:
                        await clearServerRecord()

                    case .referenceViolation:
                        guard
                            let recordPrimaryKey = failedRecord.recordID.recordPrimaryKey,
                            let table = registry[failedRecord.recordType],
                            foreignKeysByTableName[table.base.primary.name]?.count == 1,
                            let foreignKey = foreignKeysByTableName[table.base.primary.name]?.first
                        else {
                            continue
                        }
                        func open<T>(_: some SQLite.Sync.Table<T>) async throws(Error) {
                            try await userDatabase.write { db in
                                try $_isSynchronizingChanges.withValue(false) {
                                    switch foreignKey.onDelete {
                                    case .cascade:
                                        try T
                                            .unscoped
                                            .where { #sql("\($0.primaryKey) = \(bind: recordPrimaryKey)") }
                                            .delete()
                                            .execute(db)

                                    case .restrict:
                                        preconditionFailure(
                                            "'RESTRICT' foreign key actions not supported for parent relationships."
                                        )

                                    case .setDefault:
                                        guard
                                            let recordType = try RecordType.find(T.primary.name).fetch.one(db),
                                            let columnInfo = recordType.tableInfo.first(where: {
                                                $0.name == foreignKey.from
                                            })
                                        else {
                                            return
                                        }
                                        let defaultValue = columnInfo.defaultValue ?? "NULL"
                                        try #sql(
                                            """
                                            UPDATE \(T.self)
                                            SET \(quote: foreignKey.from) = (\(raw: defaultValue))
                                            WHERE (\(T.primaryKey)) = (\(bind: recordPrimaryKey))
                                            """
                                        )
                                        .execute(db)

                                    case .setNull:
                                        try #sql(
                                            """
                                            UPDATE \(T.self)
                                            SET \(quote: foreignKey.from) = NULL
                                            WHERE (\(T.primaryKey)) = (\(bind: recordPrimaryKey))
                                            """
                                        )
                                        .execute(db)

                                    case .noAction:
                                        preconditionFailure(
                                            "'NO ACTION' foreign key actions not supported for parent relationships."
                                        )
                                    }
                                }
                            }
                        }
                        do throws(Error) {
                            try await open(table)
                        } catch {
                            surface(error)
                        }

                    case .permissionFailure:
                        guard
                            let recordPrimaryKey = failedRecord.recordID.recordPrimaryKey,
                            let table = registry[failedRecord.recordType]
                        else { continue }
                        func open<T>(_: some SQLite.Sync.Table<T>) async throws(Error) {
                            do throws(Error) {
                                let serverRecord = try await retrying { () async throws(Error) in
                                    try await Error.lift {
                                        try await container.sharedCloudDatabase.record(for: failedRecord.recordID)
                                    }
                                }
                                await upsertFromServerRecord(serverRecord, force: true)
                                await settle(saves: [failedRecord.recordID])
                            } catch .cloudKit(let error) where error.code == .unknownItem {
                                try await userDatabase.write { db in
                                    try T
                                        .unscoped
                                        .where { #sql("\($0.primaryKey) = \(bind: recordPrimaryKey)") }
                                        .delete()
                                        .execute(db)
                                }
                                await settle(saves: [failedRecord.recordID])
                            }
                        }
                        do throws(Error) {
                            try await open(table)
                        } catch {
                            surface(error)
                        }

                    case .batchRequestFailed:
                        newPendingRecordZoneChanges.append(.saveRecord(failedRecord.recordID))

                    case .networkFailure, .networkUnavailable, .zoneBusy, .serviceUnavailable,
                        .notAuthenticated, .operationCancelled,
                        .internalError, .partialFailure, .badContainer, .requestRateLimited, .missingEntitlement,
                        .invalidArguments, .resultsTruncated, .assetFileNotFound,
                        .assetFileModified, .incompatibleVersion, .constraintViolation, .changeTokenExpired,
                        .badDatabase, .quotaExceeded, .limitExceeded, .userDeletedZone, .tooManyParticipants,
                        .alreadyShared, .managedAccountRestricted, .participantMayNeedVerification,
                        .serverResponseLost, .assetNotAvailable, .accountTemporarilyUnavailable:
                        continue

                    #if canImport(FoundationModels)
                        case .participantAlreadyInvited:
                            continue
                    #endif

                    @unknown default:
                        continue
                    }
                }

                let enqueuedUnsyncedRecordID: Bool
                do throws(Error) {
                    enqueuedUnsyncedRecordID = try await userDatabase.write { db in
                        var enqueuedUnsyncedRecordID = false
                        for (failedRecordID, error) in failedRecordDeletes {
                            switch error.code {
                            case .referenceViolation:
                                enqueuedUnsyncedRecordID = true
                                try UnsyncedRecordID.insert {
                                    UnsyncedRecordID(recordID: failedRecordID)
                                } onConflictDoUpdate: { _ in
                                }
                                .execute(db)
                                syncEngine.state.remove(pendingRecordZoneChanges: [.deleteRecord(failedRecordID)])

                            case .batchRequestFailed:
                                syncEngine.state.add(pendingRecordZoneChanges: [.deleteRecord(failedRecordID)])

                            case .networkFailure, .networkUnavailable, .zoneBusy, .serviceUnavailable,
                                .notAuthenticated, .operationCancelled, .internalError, .partialFailure,
                                .badContainer, .requestRateLimited, .missingEntitlement, .invalidArguments,
                                .resultsTruncated, .assetFileNotFound, .assetFileModified, .incompatibleVersion,
                                .constraintViolation, .changeTokenExpired, .badDatabase, .quotaExceeded,
                                .limitExceeded, .userDeletedZone, .tooManyParticipants, .alreadyShared,
                                .managedAccountRestricted, .participantMayNeedVerification, .serverResponseLost,
                                .assetNotAvailable, .accountTemporarilyUnavailable, .permissionFailure,
                                .unknownItem, .serverRecordChanged, .serverRejectedRequest, .zoneNotFound:
                                break

                            #if canImport(FoundationModels)
                                case .participantAlreadyInvited:
                                    break
                            #endif

                            @unknown default:
                                break
                            }
                        }
                        return enqueuedUnsyncedRecordID
                    }
                } catch {
                    surface(error)
                    enqueuedUnsyncedRecordID = false
                }
                if enqueuedUnsyncedRecordID {
                    await handleFetchedRecordZoneChanges(syncEngine: syncEngine)
                }

                let again = Set(
                    newPendingRecordZoneChanges.compactMap(\.id)
                        + failedRecordDeletes.compactMap { id, error in error.code == .batchRequestFailed ? id : nil }
                )
                let saved = !savedRecords.isEmpty || !deletedRecordIDs.isEmpty
                state.withLock { state in
                    guard state.engines.isRunning else { return }
                    state.resends[syncEngine.database.databaseScope, default: State.Resend()]
                        .note(saved: saved, again: again)
                }

                await updateQuota(
                    refused: Set(
                        failedRecordSaves.compactMap { record, error in
                            error.code == .quotaExceeded ? record.recordID : nil
                        }
                    ),
                    saved: !savedRecords.isEmpty,
                    syncEngine: syncEngine
                )
            }

            private func updateQuota(
                refused: Set<CKRecord.ID>,
                saved: Bool,
                syncEngine: some SyncEngineProtocol
            ) async {
                let scope = syncEngine.database.databaseScope
                if !refused.isEmpty {
                    let filled = state.withLock { state in
                        let filled = state.refused[scope] == nil
                        state.refused[scope, default: []].formUnion(refused)
                        return filled
                    }
                    if filled { await delegate.quota(.exceeded, in: scope) }
                } else if saved, let refused = state.withLock({ $0.refused.removeValue(forKey: scope) }) {
                    do throws(Error) {
                        let names = Set(refused.map(\.recordName))
                        let changes = try await metadatabase.read { db in
                            try SQLite.Sync.Change.all.fetch.all(db)
                        }
                        syncEngine.state.add(
                            pendingRecordZoneChanges: changes.filter { names.contains($0.recordName) }
                                .map(\.pending)
                                .filter { change in change.id.map { refused.contains($0) } ?? false }
                        )
                    } catch {
                        surface(error)
                    }
                    await delegate.quota(.restored, in: scope)
                }
            }

            private func resend(_ syncEngine: some SyncEngineProtocol) {
                let scope = syncEngine.database.databaseScope
                guard
                    state.withLock({ $0.resends[scope]?.consume() ?? false }),
                    !syncEngine.state.pendingRecordZoneChanges.isEmpty
                else { return }
                state.withLock { state in
                    guard state.engines.isRunning else { return }
                    let previous = state.resends[scope]?.task
                    // swift-linter:disable:next detached task
                    // REASON: a `Task` inherits the callback it starts in, and CloudKit traps on a send from there; the state holds this one and stop() cancels it.
                    state.resends[scope, default: State.Resend()].task = Task.detached { [self] in
                        await previous?.value
                        guard !Task.isCancelled else { return }
                        do throws(Error) {
                            try await Error.lift {
                                try await syncEngine.sendChanges(CKSyncEngine.SendChangesOptions(scope: .all))
                            }
                        } catch .cloudKit(let error) where error.code == .partialFailure || error.code.transient {
                        } catch {
                            surface(error)
                        }
                    }
                }
            }

            func retrying<T, Thrown: Swift.Error>(
                _ request: () async throws(Thrown) -> T
            ) async throws(Error) -> T {
                var retries = 0
                while true {
                    do throws(Error) {
                        return try await Error.lift(request)
                    } catch .cloudKit(let error) where retries < 5 && error.code.limited {
                        retries += 1
                        try await Error.lift {
                            try await clock.sleep(for: .seconds(error.retryAfterSeconds ?? 1))
                        }
                    }
                }
            }

            func records(
                for ids: [CKRecord.ID],
                in database: some CloudDatabase
            ) async throws(Error) -> [CKRecord.ID: Result<CKRecord, any Swift.Error>] {
                var results: [CKRecord.ID: Result<CKRecord, any Swift.Error>] = [:]
                for start in stride(from: 0, to: ids.count, by: 150) {
                    let batch = Array(ids.dropFirst(start).prefix(150))
                    let fetched = try await retrying { () async throws(Error) in
                        try await Error.lift { try await database.records(for: batch) }
                    }
                    results.merge(fetched) { _, last in last }
                }
                return results
            }

            private func cacheShare(_ share: CKShare) async throws(Error) {
                let metadata = try await retrying { () async throws(Error) in
                    try await container.metadata(for: share, shouldFetchRootRecord: false)
                }
                guard let rootRecordID = metadata.hierarchicalRootRecordID
                else { return }
                try await userDatabase.write { db in
                    try SQLite.Sync.Metadata
                        .find(rootRecordID)
                        .update { $0.share = #bind(share) }
                        .execute(db)
                }
            }

            func deleteShares(shareRecordIDs: [CKRecord.ID]) async throws(Error) {
                let deleted = Set(shareRecordIDs)
                let rootRecordIDs = try await metadatabase.read { db in
                    try SQLite.Sync.Metadata
                        .where(\.isShared)
                        .select { ($0.share, $0.recordName, $0.zoneName, $0.ownerName) }
                        .fetch.all(db)
                        .compactMap { share, recordName, zoneName, ownerName -> CKRecord.ID? in
                            guard let share, deleted.contains(share.recordID) else { return nil }
                            return CKRecord.ID(
                                recordName: recordName,
                                zoneID: CKRecordZone.ID(zoneName: zoneName, ownerName: ownerName)
                            )
                        }
                }
                let results = try await records(for: rootRecordIDs, in: container.privateCloudDatabase)
                try await userDatabase.write { db throws(Error) in
                    for (rootRecordID, result) in results {
                        try Error.lift {
                            let rootRecord = try result.get()
                            try SQLite.Sync.Metadata
                                .find(rootRecordID)
                                .update {
                                    $0.setLastKnownServerRecord(rootRecord)
                                    $0.share = #bind(nil)
                                }
                                .execute(db)
                        }
                    }
                }
            }

            private func upsertFromServerRecord(
                _ serverRecord: CKRecord,
                force: Bool = false
            ) async {
                do throws(Error) {
                    try await userDatabase.write { db in
                        upsertFromServerRecord(serverRecord, force: force, db: db)
                    }
                } catch {
                    surface(error)
                }
            }

            private func upsertFromServerRecord(
                _ serverRecord: CKRecord,
                force: Bool = false,
                db: borrowing SQLite.Connection
            ) {
                do throws(Error) {
                    guard
                        let recordPrimaryKey = serverRecord.recordID.recordPrimaryKey,
                        serverRecord.encryptedValues[CKRecord.modification.key] != nil
                            || serverRecord.encryptedValues[CKRecord.modification.legacy] != nil
                    else {
                        return
                    }
                    if !force, let fetched = serverRecord._modificationDate {
                        let known = try Error.lift {
                            try SQLite.Sync.Metadata.find(serverRecord.recordID).select(\.lastKnownServerRecord).fetch.one(db)
                        }
                        if let stored = known??._modificationDate, fetched < stored {
                            try Error.lift {
                                try UnsyncedRecordID.find(serverRecord.recordID)
                                    .update {
                                        $0.record = #bind(nil)
                                        $0.assets = #bind(nil)
                                    }
                                    .execute(db)
                            }
                            return
                        }
                    }

                    let modified = try Error.lift { () throws(Time.Instant.Error) in
                        try Time.Instant.Offset<Time.Epoch.Unix, Time.Nanosecond>(serverRecord.userModificationTime)
                    }
                    try SQLite.Sync.Engine.Error.lift {
                        try SQLite.Sync.Metadata.insert {
                            SQLite.Sync.Metadata(
                                recordPrimaryKey: recordPrimaryKey,
                                recordType: serverRecord.recordType,
                                zoneName: serverRecord.recordID.zoneID.zoneName,
                                ownerName: serverRecord.recordID.zoneID.ownerName,
                                parentRecordPrimaryKey: serverRecord.parent?.recordID.recordPrimaryKey,
                                parentRecordType: serverRecord.parent?.recordID.tableName,
                                lastKnownServerRecord: serverRecord,
                                _lastKnownServerRecordAllFields: serverRecord,
                                share: nil,
                                userModificationTime: modified.instant
                            )
                        } existing: {
                            ($0.recordPrimaryKey, $0.recordType)
                        } doUpdate: {
                            if registry[serverRecord.recordType] == nil {
                                $0.setLastKnownServerRecord(serverRecord)
                            } else {
                                $0.zoneName = serverRecord.recordID.zoneID.zoneName
                                $0.ownerName = serverRecord.recordID.zoneID.ownerName
                            }
                        }
                        .execute(db)
                    }

                    guard
                        let metadata = try Error.lift({ try SQLite.Sync.Metadata.find(serverRecord.recordID).fetch.one(db) }),
                        let table = registry[serverRecord.recordType]
                    else {
                        return
                    }

                    let kept = Time.Instant.Offset<Time.Epoch.Unix, Time.Nanosecond>(metadata.userModificationTime)
                    let keptTime = try Error.lift { () throws(Time.Instant.Error) in try kept.value }
                    serverRecord.userModificationTime = keptTime

                    func open<T>(_ table: some SQLite.Sync.Table<T>, _ db: borrowing SQLite.Connection) throws(Error) {
                        var columnNames: [String] = T.Definition.writable.map(\.name)
                        let allFields = metadata._lastKnownServerRecordAllFields
                        let fieldTimes = try Error.lift { try Self.fieldTimes(serverRecord.recordID, db: db) }
                        if !force,
                            allFields != nil || !fieldTimes.isEmpty,
                            let row = try Error.lift({
                                try T.unscoped.find(#sql("\(bind: metadata.recordPrimaryKey)")).fetch.one(db)
                            })
                        {
                            do throws(Error) {
                                let superseded = try serverRecord.update(
                                    with: allFields,
                                    row: T(output: row),
                                    columnNames: &columnNames,
                                    parentForeignKey: foreignKeysByTableName[T.primary.name]?.count == 1
                                        ? foreignKeysByTableName[T.primary.name]?.first
                                        : nil,
                                    userModificationTime: keptTime,
                                    fieldTimes: fieldTimes,
                                    files: files
                                )
                                for (field, time) in superseded {
                                    try Error.lift {
                                        try FieldTime.find(serverRecord.recordID)
                                            .where { $0.key.eq(field) }
                                            .update { $0.time = time }
                                            .execute(db)
                                    }
                                }
                            } catch {
                                surface(error)
                            }
                        }

                        let saved: Result<Void, ISO.`9075`.Error> = $_currentZoneID.withValue(serverRecord.recordID.zoneID) {
                            do throws(ISO.`9075`.Error) {
                                let written = upsert(
                                    table,
                                    record: serverRecord,
                                    columnNames: columnNames,
                                    files: files
                                )
                                try #sql(written.query).execute(db)
                                try UnsyncedRecordID.find(serverRecord.recordID).delete().execute(db)
                                try UnreadAsset.find(serverRecord.recordID).delete().execute(db)
                                for field in written.unread.sorted() {
                                    try UnreadAsset.insert {
                                        UnreadAsset(recordID: serverRecord.recordID, field: field)
                                    }
                                    .execute(db)
                                }
                                try SQLite.Sync.Metadata
                                    .find(serverRecord.recordID)
                                    .update { $0.setLastKnownServerRecord(serverRecord) }
                                    .execute(db)
                                return .success(())
                            } catch {
                                return .failure(error)
                            }
                        }
                        if case .failure(let error) = saved {
                            try UnsyncedRecordID.keep(serverRecord, files: files, db: db)
                            guard SQLite.Error(error).extendedCode == .constraint(.foreign)
                            else {
                                throw .database(SQLite.Error(error))
                            }
                        }
                    }
                    try open(table, db)
                } catch {
                    surface(error)
                }
            }

            private static func fieldTimes(
                _ recordID: CKRecord.ID,
                db: borrowing SQLite.Connection
            ) throws(ISO.`9075`.Error) -> [String: Int64] {
                Dictionary(
                    uniqueKeysWithValues: try FieldTime.find(recordID).fetch.all(db).map { ($0.key, $0.time) }
                )
            }

            private func refreshLastKnownServerRecord(_ record: CKRecord) async {
                do throws(Error) {
                    try await userDatabase.write { db in
                        let metadata = try SQLite.Sync.Metadata.find(record.recordID).fetch.one(db)
                        let update =
                            SQLite.Sync.Metadata
                            .find(record.recordID)
                            .update { $0.setLastKnownServerRecord(record) }

                        if let lastKnownDate = metadata?.lastKnownServerRecord?._modificationDate {
                            if let recordDate = record._modificationDate, lastKnownDate <= recordDate {
                                try update.execute(db)
                            }
                        } else {
                            try update.execute(db)
                        }
                    }
                } catch {
                    surface(error)
                }
            }

            private func updateQuery<T>(
                for _: some SQLite.Sync.Table<T>,
                record: CKRecord,
                columnNames: some Swift.Collection<String>,
                changedColumnNames: some Swift.Collection<String>
            ) throws(Error) -> ISO.`9075`.Fragment {
                let nonPrimaryKeyChangedColumns =
                    changedColumnNames
                    .filter {
                        $0 != T.primaryKey.name && record.hasSet(key: $0)
                    }
                guard
                    !nonPrimaryKeyChangedColumns.isEmpty
                else {
                    return ""
                }
                var query: ISO.`9075`.Fragment = "INSERT INTO \(T.self) ("
                query.append(columnNames.map { "\(quote: $0)" }.joined(separator: ", "))
                query.append(") VALUES (")
                for (index, columnName) in columnNames.enumerated() {
                    if index > 0 { query.append(", ") }
                    if let asset = record[columnName] as? CKAsset {
                        query.append([Byte](try data(of: asset, column: columnName)).fragment)
                    } else {
                        query.append(record.encryptedValues[columnName]?.fragment ?? "NULL")
                    }
                }
                query.append(") ON CONFLICT(\(quote: T.primaryKey.name)) DO UPDATE SET ")
                query.append(" ")
                for (index, columnName) in nonPrimaryKeyChangedColumns.enumerated() {
                    if index > 0 { query.append(",") }
                    if let asset = record[columnName] as? CKAsset {
                        query.append("\(quote: columnName) = \([Byte](try data(of: asset, column: columnName)).fragment)")
                    } else {
                        query.append(
                            """
                            \(quote: columnName) = \
                            \(record.encryptedValues[columnName]?.fragment ?? #""excluded".\#(quote: columnName)"#)
                            """
                        )
                    }
                }
                return query
            }

            private func data(of asset: CKAsset, column: String) throws(Error) -> Data {
                guard let url = asset.fileURL else { throw .assetDataNotFound(column: column) }
                do throws(Error) {
                    return try files.load(url)
                } catch {
                    throw .assetDataNotFound(column: column)
                }
            }
        }

        extension CKSyncEngine.PendingRecordZoneChange {
            var id: CKRecord.ID? {
                switch self {
                case .saveRecord(let id):
                    return id

                case .deleteRecord(let id):
                    return id

                @unknown default:
                    return nil
                }
            }
        }

        extension CKRecord.ID {
            var tableName: String? {
                guard
                    let i = recordName.utf8.lastIndex(of: UTF8.CodeUnit(ascii: ":")),
                    let j = recordName.utf8.index(i, offsetBy: 1, limitedBy: recordName.utf8.endIndex)
                else { return nil }
                let recordTypeBytes = recordName.utf8[j...]
                guard !recordTypeBytes.isEmpty else { return nil }
                return String(Substring(recordTypeBytes))
            }

            var recordPrimaryKey: String? {
                guard
                    let i = recordName.utf8.lastIndex(of: UTF8.CodeUnit(ascii: ":"))
                else { return nil }
                let recordPrimaryKeyBytes = recordName.utf8[..<i]
                guard
                    !recordPrimaryKeyBytes.isEmpty
                else { return nil }
                return String(Substring(recordPrimaryKeyBytes))
            }
        }

        extension String {
            package static let sqliteCloudKitSchemaName = "rulecodes_icloud"
        }

        extension URL {
            package static func metadatabase(
                databasePath: Path::Path?,
                containerIdentifier: String?
            ) throws(SQLite.Sync.Engine.Error) -> URL {
                struct InvalidDatabasePath: Swift.Error {}
                guard let databaseURL = URL(string: databasePath?.string ?? ":memory:")
                else {
                    throw SQLite.Sync.Engine.Error.underlying(InvalidDatabasePath())
                }
                guard !databaseURL.isInMemory
                else {
                    return URL.temporaryDirectory.appending(
                        component: "\(String.sqliteCloudKitSchemaName)-\(UUID().uuidString).sqlite"
                    )
                }
                return
                    databaseURL.deletingLastPathComponent().appending(
                        component: ".\(databaseURL.deletingPathExtension().lastPathComponent)"
                    )
                    .appendingPathExtension("metadata\(containerIdentifier.map { "-\($0)" } ?? "").sqlite")
            }

            package static func metadatabase(
                userDatabase: UserDatabase,
                containerIdentifier: String?
            ) async throws(SQLite.Sync.Engine.Error) -> URL {
                let url = try metadatabase(
                    databasePath: userDatabase.path,
                    containerIdentifier: containerIdentifier
                )
                guard userDatabase.path == nil else { return url }
                let attachedPath: String? = try await userDatabase.read { db in
                    try SQLite.Pragma.Database.List
                        .where { $0.name.eq(String.sqliteCloudKitSchemaName) }
                        .select(\.file)
                        .fetch.one(db)
                }
                return attachedPath.map { URL(filePath: $0) } ?? url
            }

            package var isTemporaryMetadatabase: Bool {
                deletingLastPathComponent().standardizedFileURL == URL.temporaryDirectory.standardizedFileURL
                    && lastPathComponent.hasPrefix("\(String.sqliteCloudKitSchemaName)-")
            }

            package var isInMemory: Bool {
                path.isEmpty
                    || path.hasPrefix(":memory:")
                    || absoluteString.hasPrefix(":memory:")
                    || URLComponents(url: self, resolvingAgainstBaseURL: false)?
                        .queryItems?
                        .contains(where: { $0.name == "mode" && $0.value == "memory" })
                        == true
            }
        }

        extension SQLite.Connection {
            public borrowing func attach(
                metadatabaseOf containerIdentifier: String? = nil,
                context: SQLite.Sync.Engine.Context = .live
            ) throws(ISO.`9075`.Error) {
                let containerIdentifier =
                    containerIdentifier
                    ?? ModelConfiguration(groupContainer: .automatic).cloudKitContainerIdentifier
                    ?? (context != .live ? "container" : nil)

                guard let containerIdentifier else {
                    throw .connection(SQLite.Sync.Engine.Schema.Error.noCloudKitContainer.debugDescription)
                }

                let databasePath = try SQLite.Pragma.Database.List.select(\.file).fetch.one(self)
                guard let databasePath else {
                    throw .connection("Expected to load a database path from the connection, but failed to do so.")
                }
                let path: String
                do throws(Error) {
                    path = try URL.metadatabase(
                        databasePath: databasePath.isEmpty ? nil : Path::Path(validating: databasePath),
                        containerIdentifier: containerIdentifier
                    )
                    .path(percentEncoded: false)
                    try SQLite.Connection.create(at: Path::Path(validating: path))
                } catch let error as SQLite.Error {
                    throw ISO.`9075`.Error(error)
                } catch {
                    throw .connection("\(error)")
                }
                try #sql(
                    """
                    ATTACH DATABASE \(bind: path) AS \(quote: .sqliteCloudKitSchemaName)
                    """
                )
                .execute(self)
            }
        }

        extension SQLite.Sync.Engine {

            fileprivate func validateSchema() throws(Error) {
                let tableNames = Set(registry.all.map { $0.base.primary.name })
                for tableName in tableNames {
                    if tableName.contains(":") {
                        throw SQLite.Sync.Engine.Error.schema(
                            SQLite.Sync.Engine.Schema.Error(
                                reason: .invalidTableName(tableName),
                                debugDescription: "Table name contains invalid character ':'"
                            )
                        )
                    }
                }
                try userDatabase.read { db in
                    for (tableName, foreignKeys) in foreignKeysByTableName {
                        let invalidForeignKey = foreignKeys.first(where: { registry[$0.table] == nil })
                        if let invalidForeignKey {
                            throw SQLite.Sync.Engine.Error.schema(
                                SQLite.Sync.Engine.Schema.Error(
                                    reason: .invalidForeignKey(invalidForeignKey),
                                    debugDescription: """
                                        Foreign key \
                                        \(tableName.debugDescription).\(invalidForeignKey.from.debugDescription) \
                                        references table \(invalidForeignKey.table.debugDescription) that is not \
                                        synchronized. Update 'SQLite.Sync.Engine.init' to synchronize \
                                        \(invalidForeignKey.table.debugDescription).
                                        """
                                )
                            )
                        }

                        if foreignKeys.count == 1,
                            let foreignKey = foreignKeys.first,
                            [.restrict, .noAction].contains(foreignKey.onDelete)
                        {
                            throw SQLite.Sync.Engine.Error.schema(
                                SQLite.Sync.Engine.Schema.Error(
                                    reason: .invalidForeignKeyAction(foreignKey),
                                    debugDescription: """
                                        Foreign key \(tableName.debugDescription).\(foreignKey.from.debugDescription) \
                                        action not supported. Must be 'CASCADE', 'SET DEFAULT' or 'SET NULL'.
                                        """
                                )
                            )
                        }
                    }

                    for table in registry.all {
                        func open<T>(_: some SQLite.Sync.Table<T>, _ db: borrowing SQLite.Connection) throws(Error) {
                            let columnsWithUniqueConstraints = try SQLite.Sync.Engine.Error.lift {
                                try SQLite.Pragma.Index.List<T>
                                    .where { $0.isUnique && $0.origin.neq("pk") }
                                    .select(\.name)
                                    .fetch.all(db)
                            }
                            if !columnsWithUniqueConstraints.isEmpty {
                                throw SQLite.Sync.Engine.Error.schema(
                                    SQLite.Sync.Engine.Schema.Error(
                                        reason: .uniquenessConstraint,
                                        debugDescription: """
                                            Uniqueness constraints are not supported for synchronized tables.
                                            """
                                    )
                                )
                            }
                        }
                        try open(table, db)
                    }
                }
            }
        }

        private func topologicalOrder(
            names: [String],
            foreignKeysByTableName: [String: [ForeignKey]]
        ) throws(SQLite.Sync.Engine.Error) -> [String: Int] {
            var graph = Graph.Sequential<String, Graph.Adjacency.List<String>>.Builder()
            var nodes: [String: Graph.Node<String>] = [:]
            for name in names { nodes[name] = graph.placeholder() }
            var referencing: [Graph.Node<String>] = []
            var tables: [Graph.Node<String>: String] = [:]
            for name in names {
                guard let node = nodes[name] else { continue }
                tables[node] = name
                let referenced = (foreignKeysByTableName[name] ?? []).map(\.table).sorted().compactMap { nodes[$0] }
                guard !referenced.isEmpty else { continue }
                referencing.append(node)
                graph.fill(node, with: .init(adjacent: referenced.reversed()))
            }
            let sorted = graph.build().traverse.topological(from: referencing, using: .list)
            guard !sorted.hasCycles else {
                throw SQLite.Sync.Engine.Error.schema(
                    SQLite.Sync.Engine.Schema.Error(
                        reason: .cycleDetected,
                        debugDescription: """
                            Cycles are not currently permitted in schemas, e.g. a table that references itself.
                            """
                    )
                )
            }
            var order: [String: Int] = [:]
            for (node, _) in sorted.reversed() {
                if let table = tables[node] { order[table] = order.count }
            }
            return order
        }

        extension SQL.Updates<SQLite.Sync.Metadata> {
            mutating func setLastKnownServerRecord(_ lastKnownServerRecord: CKRecord?) {
                self.zoneName = lastKnownServerRecord?.recordID.zoneID.zoneName ?? self.zoneName
                self.ownerName = lastKnownServerRecord?.recordID.zoneID.ownerName ?? self.ownerName
                self.lastKnownServerRecord = #bind(lastKnownServerRecord)
                self._lastKnownServerRecordAllFields = #bind(lastKnownServerRecord)
                if let lastKnownServerRecord {
                    self.userModificationTime = #sql(
                        """
                        max(\(self.userModificationTime), \(lastKnownServerRecord.userModificationTime))
                        """
                    )
                }
            }
        }

        private func upsert<T>(
            _: some SQLite.Sync.Table<T>,
            record: CKRecord,
            columnNames: some Swift.Collection<String>,
            files: some SQLite.Sync.Files
        ) -> (query: ISO.`9075`.Fragment, unread: Set<String>) {
            var assets: [String: [Byte]] = [:]
            var unreadable: Set<String> = []
            let setColumnNames = T.Definition.writable.map(\.name)
                .filter { record.hasSet(key: $0) }
            guard !setColumnNames.isEmpty
            else {
                return ("", [])
            }
            for columnName in setColumnNames {
                guard let asset = record[columnName] as? CKAsset else { continue }
                guard let url = asset.fileURL else {
                    unreadable.insert(columnName)
                    continue
                }
                do throws(SQLite.Sync.Engine.Error) {
                    assets[columnName] = [Byte](try files.load(url))
                } catch {
                    unreadable.insert(columnName)
                }
            }
            let primaryKey = record.encryptedValues[T.primaryKey.name]?.fragment ?? "NULL"
            let unread = unreadable.filter { columnNames.contains($0) }
            let columnNames = columnNames.filter { setColumnNames.contains($0) && !unreadable.contains($0) }
            let hasNonPrimaryKeyColumns = columnNames.contains { $0 != T.primaryKey.name }
            var query: ISO.`9075`.Fragment = "INSERT INTO \(T.self) ("
            query.append(setColumnNames.map { "\(quote: $0)" }.joined(separator: ", "))
            query.append(") VALUES (")
            query.append(
                setColumnNames
                    .map { columnName in
                        if unreadable.contains(columnName) {
                            return """
                                (SELECT \(quote: columnName) FROM \(T.self) \
                                WHERE \(quote: T.primaryKey.name) = \(primaryKey))
                                """
                        }
                        guard let bytes = assets[columnName] else {
                            return record.encryptedValues[columnName]?.fragment ?? "NULL"
                        }
                        return bytes.fragment
                    }
                    .joined(separator: ", ")
            )
            query.append(") ON CONFLICT(\(quote: T.primaryKey.name)) DO")
            if hasNonPrimaryKeyColumns {
                query.append(" UPDATE SET ")
                query.append(
                    columnNames
                        .filter { $0 != T.primaryKey.name }
                        .map {
                            """
                            \(quote: $0) = "excluded".\(quote: $0)
                            """
                        }
                        .joined(separator: ", ")
                )
            } else {
                query.append(" NOTHING")
            }
            return (query, unread)
        }

        @TaskLocal package var _isSynchronizingChanges = false
        @TaskLocal package var _currentZoneID: CKRecordZone.ID?
        @DatabaseFunction("rulecodes_icloud_currentZoneName")
        func currentZoneName() -> String? {
            _currentZoneID?.zoneName
        }
        @DatabaseFunction("rulecodes_icloud_currentOwnerName")
        func currentOwnerName() -> String? {
            _currentZoneID?.ownerName
        }

        #if DEBUG
            private struct NextRecordZoneChangeBatchLoggingState {
                var events: [String] = []
                var recordTypes: [String] = []
                var recordNames: [String] = []
            }

            extension NextRecordZoneChangeBatchLoggingState {
                var tabularDescription: String? {
                    guard !events.isEmpty
                    else { return nil }
                    var dataFrame: DataFrame = [
                        "event": events,
                        "recordType": recordTypes,
                        "recordName": recordNames,
                    ]
                    dataFrame.sort(
                        on: ColumnID("event", String.self),
                        ColumnID("recordType", String.self),
                        ColumnID("recordName", String.self)
                    )
                    var formattingOptions = FormattingOptions(
                        maximumLineWidth: 120,
                        maximumCellWidth: 80,
                        maximumRowCount: 50,
                        includesColumnTypes: false
                    )
                    formattingOptions.includesRowAndColumnCounts = false
                    formattingOptions.includesRowIndices = false
                    return
                        dataFrame
                        .description(options: formattingOptions)
                        .replacing("\n", with: "\n  ")
                }
            }
        #endif

    #endif

#endif
