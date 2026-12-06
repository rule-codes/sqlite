#if CloudKit && canImport(CloudKit)
    import Synchronization
    import CloudKit
    import Foundation
    import OSLog
    import IETF_RFC_4122
    import SQL
    import SQLite
    public import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import Testing

    /// Raises the limit of open files, once. Every test opens a user database and a metadatabase, and the tests run
    /// at once: on the iOS simulator, where each takes seconds, they pass the default limit of 256 together.
    private let raisedOpenFileLimit: Void = {
        var limit = rlimit()
        guard unsafe getrlimit(RLIMIT_NOFILE, &limit) == 0 else { return }
        limit.rlim_cur = min(limit.rlim_max, 8192)
        _ = unsafe setrlimit(RLIMIT_NOFILE, &limit)
    }()

    extension SQLite.Sync.Engine {
        @Suite(.timeLimit(.minutes(5)))
        class Fixture: @unchecked Sendable {
            let userDatabase: UserDatabase
            let container: SQLite.Sync.Engine.Mock.Container
            let syncEngine: SQLite.Sync.Engine
            let memory: SQLite.Sync.Memory
            let notificationCenter: NotificationCenter
            let testClock: Stepper
            let time: Ticker
            let uuid: Incrementing

            var now: Int64 {
                time.nanoseconds
            }

            init(
                accountStatus: CKAccountStatus = .available,
                attachMetadatabase: Bool = false,
                startImmediately: Bool = true,
                delegate: (any SQLite.Sync.Engine.Delegate)? = nil,
                context: SQLite.Sync.Engine.Context = .test,
                prepareDatabase: @Sendable (UserDatabase) async throws -> Void = { _ in }
            ) async throws {
                raisedOpenFileLimit
                let containerIdentifier =
                    "iCloud.org.swift-institute.SQLite.Testing.\(ProcessInfo.processInfo.globallyUniqueString)"
                let files = SQLite.Sync.Memory()
                files.register()
                let userDatabase = UserDatabase(
                    database: try await cloudKitTestDatabase(
                        containerIdentifier: containerIdentifier,
                        attachMetadatabase: attachMetadatabase
                    )
                )
                try await prepareDatabase(userDatabase)
                let privateDatabase = SQLite.Sync.Engine.Mock.Database(databaseScope: .private, files: files)
                let sharedDatabase = SQLite.Sync.Engine.Mock.Database(databaseScope: .shared, files: files)
                let container = SQLite.Sync.Engine.Mock.Container(
                    accountStatus: accountStatus,
                    containerIdentifier: containerIdentifier,
                    privateCloudDatabase: privateDatabase,
                    sharedCloudDatabase: sharedDatabase
                )
                privateDatabase.set(container: container)
                sharedDatabase.set(container: container)
                let notificationCenter = NotificationCenter()
                let testClock = Stepper()
                let time = Ticker()
                let uuid = Incrementing()
                self.userDatabase = userDatabase
                self.container = container
                self.memory = files
                self.notificationCenter = notificationCenter
                self.testClock = testClock
                self.time = time
                self.uuid = uuid
                self.syncEngine = try await SQLite.Sync.Engine(
                    container: container,
                    userDatabase: userDatabase,
                    delegate: delegate,
                    tables: Reminder.self,
                    Checklist.self,
                    Cover.self,
                    Tag.self,
                    Tagging.self,
                    Parent.self,
                    Nulling.self,
                    Defaulting.self,
                    Alpha.self,
                    Beta.self,
                    Gamma.self,
                    Sliced.self,
                    privateTables: Pin.self,
                    startImmediately: startImmediately,
                    files: files,
                    now: { time() },
                    uuid: { uuid() },
                    clock: testClock,
                    context: context
                )
                guard startImmediately, accountStatus == .available
                else { return }
                await syncEngine.handleEvent(
                    .accountChange(changeType: .signIn(currentUser: currentUserRecordID)),
                    syncEngine: syncEngine.private
                )
                await syncEngine.handleEvent(
                    .accountChange(changeType: .signIn(currentUser: currentUserRecordID)),
                    syncEngine: syncEngine.shared
                )
                try await syncEngine.process(databaseChangesIn: .private)
            }

            func signOut() async {
                container._accountStatus.withLock { $0 = .noAccount }
                await syncEngine.handleEvent(
                    .accountChange(changeType: .signOut(previousUser: previousUserRecordID)),
                    syncEngine: syncEngine.private
                )
                await syncEngine.handleEvent(
                    .accountChange(changeType: .signOut(previousUser: previousUserRecordID)),
                    syncEngine: syncEngine.shared
                )
            }

            func softSignOut() async {
                container._accountStatus.withLock { $0 = .temporarilyUnavailable }
            }

            func signIn() async {
                container._accountStatus.withLock { $0 = .available }
                syncEngine.private.state.removeAll()
                syncEngine.shared.state.removeAll()
                await syncEngine.handleEvent(
                    .accountChange(changeType: .signIn(currentUser: currentUserRecordID)),
                    syncEngine: syncEngine.private
                )
                await syncEngine.handleEvent(
                    .accountChange(changeType: .signIn(currentUser: currentUserRecordID)),
                    syncEngine: syncEngine.shared
                )
            }

            func withTime<R>(
                advancedBy seconds: Int64,
                _ operation: () throws -> R
            ) rethrows -> R {
                time.advance(by: seconds)
                defer { time.advance(by: -seconds) }
                return try operation()
            }

            func withTime<R>(
                advancedBy seconds: Int64,
                _ operation: () async throws -> R
            ) async rethrows -> R {
                time.advance(by: seconds)
                defer { time.advance(by: -seconds) }
                return try await operation()
            }

            deinit {
                defer { memory.unregister() }
                guard syncEngine.isRunning
                else { return }

                syncEngine.shared.assertFetchChangesScopes([])
                syncEngine.shared.state.assertPendingDatabaseChanges([])
                syncEngine.shared.state.assertPendingRecordZoneChanges([])
                syncEngine.shared.assertAcceptedShareMetadata([])
                syncEngine.private.assertFetchChangesScopes([])
                syncEngine.private.state.assertPendingDatabaseChanges([])
                syncEngine.private.state.assertPendingRecordZoneChanges([])
                syncEngine.private.assertAcceptedShareMetadata([])

                // swift-linter:disable:next do throws for typed catch
                // REASON: The closure under test throws errors of several types, so the catch has no single type to name.
                do {
                    try syncEngine.metadatabase.read { db in
                        try #expect(UnsyncedRecordID.count().fetch.one(db) == 0)
                    }
                } catch {
                    Issue.record(error)
                }
            }
        }
    }

    extension SQLite.Sync.Engine {
        nonisolated static let defaultTestZone = CKRecordZone(zoneName: "zone")

        convenience init<
            each T1: SQL.Keyed.Table & SendableMetatype,
            each T2: SQL.Keyed.Table & SendableMetatype
        >(
            container: SQLite.Sync.Engine.Mock.Container,
            userDatabase: UserDatabase,
            delegate: (any SQLite.Sync.Engine.Delegate)? = nil,
            tables: repeat (each T1).Type,
            privateTables: repeat (each T2).Type,
            startImmediately: Bool = true,
            files: SQLite.Sync.Memory = SQLite.Sync.Memory(),
            now: @escaping @Sendable () -> Date = { Date(timeIntervalSince1970: 0) },
            uuid: @escaping @Sendable () -> IETF.RFC.`4122`.UUID = Incrementing().callAsFunction,
            clock: Stepper = Stepper(),
            context: Context = .test
                // swift-linter:disable:next untyped throws
                // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
        ) async throws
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
            try await self.init(
                container: container,
                userDatabase: userDatabase,
                delegate: delegate,
                tables: allTables,
                privateTables: allPrivateTables,
                startImmediately: startImmediately,
                files: files,
                now: now,
                uuid: uuid,
                clock: clock,
                context: context
            )
        }

        convenience init(
            container: SQLite.Sync.Engine.Mock.Container,
            userDatabase: UserDatabase,
            delegate: (any SQLite.Sync.Engine.Delegate)? = nil,
            tables: [any SQLite.Sync.Table],
            privateTables: [any SQLite.Sync.Table] = [],
            startImmediately: Bool = true,
            files: SQLite.Sync.Memory = SQLite.Sync.Memory(),
            now: @escaping @Sendable () -> Date = { Date(timeIntervalSince1970: 0) },
            uuid: @escaping @Sendable () -> IETF.RFC.`4122`.UUID = Incrementing().callAsFunction,
            clock: Stepper = Stepper(),
            context: Context = .test
                // swift-linter:disable:next untyped throws
                // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
        ) async throws {
            try await self.init(
                container: container,
                defaultZone: Self.defaultTestZone,
                defaultSyncEngines: { _, syncEngine in
                    (
                        private: SQLite.Sync.Engine.Mock.Engine(
                            database: container.privateCloudDatabase,
                            parent: syncEngine,
                            state: SQLite.Sync.Engine.Mock.Engine.State()
                        ),
                        shared: SQLite.Sync.Engine.Mock.Engine(
                            database: container.sharedCloudDatabase,
                            parent: syncEngine,
                            state: SQLite.Sync.Engine.Mock.Engine.State()
                        )
                    )
                },
                userDatabase: userDatabase,
                logger: Logger(.disabled),
                delegate: delegate,
                tables: tables,
                privateTables: privateTables,
                files: files,
                now: now,
                uuid: uuid,
                clock: clock,
                context: context
            )
            try await install()
            if startImmediately {
                try await start()
            }
        }
    }

    private let previousUserRecordID = CKRecord.ID(recordName: "previousUser")
    private let currentUserRecordID = CKRecord.ID(recordName: "currentUser")

    extension Int: SQLite.Sync.Identifier {}
#endif
