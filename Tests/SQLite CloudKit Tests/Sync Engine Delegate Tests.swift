#if CloudKit && canImport(CloudKit)
    import CloudKit
    import SQL
    import SQLite
    import SQLite_SQL
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import SQL_Foundation_Integration
    import SQLite_Test
    import SQLite_Test_Support
    import Synchronization
    import Testing
    import Test_Runner_Inline_Snapshot

    extension SQLite.Sync.Engine.Fixture {
        @Suite(.timeLimit(.minutes(5)))
        @MainActor
        final class `Sync engine delegate`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
            init() async throws {
                try await super.init(delegate: AccountChangeRecordingDelegate())
            }

            @Test func `account change calls the delegate`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                await signOut()

                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Checklist.all
                } matches: {
                    """
                    ┌─────────────────────┐
                    │ Checklist(          │
                    │   id: 1,            │
                    │   title: "Personal" │
                    │ )                   │
                    └─────────────────────┘
                    """
                }
                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.all
                } matches: {
                    """
                    ┌────────────────────────────────────────────────────────────────────┐
                    │ Metadata(                                                          │
                    │   id: ID(recordPrimaryKey: "1", recordType: "remindersLists"),     │
                    │   zoneName: "zone",                                                │
                    │   ownerName: "__defaultOwner__",                                   │
                    │   recordName: "1:remindersLists",                                  │
                    │   parentRecordID: nil,                                             │
                    │   parentRecordName: nil,                                           │
                    │   lastKnownServerRecord: CKRecord(                                 │
                    │     recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__), │
                    │     recordType: "remindersLists",                                  │
                    │     parent: nil,                                                   │
                    │     share: nil                                                     │
                    │   ),                                                               │
                    │   _lastKnownServerRecordAllFields: CKRecord(                       │
                    │     recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__), │
                    │     recordType: "remindersLists",                                  │
                    │     parent: nil,                                                   │
                    │     share: nil,                                                    │
                    │     id: 1,                                                         │
                    │     title: "Personal"                                              │
                    │   ),                                                               │
                    │   share: nil,                                                      │
                    │   _isDeleted: false,                                               │
                    │   _hasLastKnownServerRecord: true,                                 │
                    │   _isShared: false,                                                │
                    │   userModificationTime: 0                                          │
                    │ )                                                                  │
                    └────────────────────────────────────────────────────────────────────┘
                    """
                }
                await snapshot(as: .state) {
                    container
                } matches: {
                    """
                    Container(
                      privateCloudDatabase: Database(
                        databaseScope: .private,
                        storage: [
                          [0]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 1,
                            title: "Personal"
                          )
                        ]
                      ),
                      sharedCloudDatabase: Database(
                        databaseScope: .shared,
                        storage: []
                      )
                    )
                    """
                }

                try await userDatabase.userWrite { db in
                    try Checklist.find(1).update { $0.title = "My stuff" }.execute(db)
                }

                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Checklist.all
                } matches: {
                    """
                    ┌─────────────────────┐
                    │ Checklist(          │
                    │   id: 1,            │
                    │   title: "My stuff" │
                    │ )                   │
                    └─────────────────────┘
                    """
                }
                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.all
                } matches: {
                    """
                    ┌────────────────────────────────────────────────────────────────────┐
                    │ Metadata(                                                          │
                    │   id: ID(recordPrimaryKey: "1", recordType: "remindersLists"),     │
                    │   zoneName: "zone",                                                │
                    │   ownerName: "__defaultOwner__",                                   │
                    │   recordName: "1:remindersLists",                                  │
                    │   parentRecordID: nil,                                             │
                    │   parentRecordName: nil,                                           │
                    │   lastKnownServerRecord: CKRecord(                                 │
                    │     recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__), │
                    │     recordType: "remindersLists",                                  │
                    │     parent: nil,                                                   │
                    │     share: nil                                                     │
                    │   ),                                                               │
                    │   _lastKnownServerRecordAllFields: CKRecord(                       │
                    │     recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__), │
                    │     recordType: "remindersLists",                                  │
                    │     parent: nil,                                                   │
                    │     share: nil,                                                    │
                    │     id: 1,                                                         │
                    │     title: "Personal"                                              │
                    │   ),                                                               │
                    │   share: nil,                                                      │
                    │   _isDeleted: false,                                               │
                    │   _hasLastKnownServerRecord: true,                                 │
                    │   _isShared: false,                                                │
                    │   userModificationTime: 0                                          │
                    │ )                                                                  │
                    └────────────────────────────────────────────────────────────────────┘
                    """
                }
                await snapshot(as: .state) {
                    container
                } matches: {
                    """
                    Container(
                      privateCloudDatabase: Database(
                        databaseScope: .private,
                        storage: [
                          [0]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 1,
                            title: "Personal"
                          )
                        ]
                      ),
                      sharedCloudDatabase: Database(
                        databaseScope: .shared,
                        storage: []
                      )
                    )
                    """
                }

                await signIn()
                try await syncEngine.process(databaseChangesIn: .private)
                #expect(try await takeUnconfirmedChanges() == ["1:remindersLists"])
            }
        }

        @Suite(.timeLimit(.minutes(5)))

        @MainActor
        final class `Sync engine delegate default implementation`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
            init() async throws {
                try await super.init(delegate: DefaultImplementationDelegate())
            }

            @Test func `account change with the default implementation deletes local data`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                await signOut()

                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Checklist.all
                } matches: {
                    """
                    (No results)
                    """
                }
                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.all
                } matches: {
                    """
                    (No results)
                    """
                }
                await snapshot(as: .state) {
                    container
                } matches: {
                    """
                    Container(
                      privateCloudDatabase: Database(
                        databaseScope: .private,
                        storage: [
                          [0]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 1,
                            title: "Personal"
                          )
                        ]
                      ),
                      sharedCloudDatabase: Database(
                        databaseScope: .shared,
                        storage: []
                      )
                    )
                    """
                }
            }
        }

        @Suite(.timeLimit(.minutes(5)))
        @MainActor
        final class `Sync engine delegate that forgets`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
            init() async throws {
                try await super.init(delegate: ForgettingDelegate())
            }

            @Test func `a delegate forgets the account and starts again from its callback`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                await container.privateCloudDatabase.access { $0.storage = [:] }

                await syncEngine.private.deliver(
                    .accountChange(
                        changeType: .switchAccounts(
                            previousUser: CKRecord.ID(recordName: "previousUser"),
                            currentUser: CKRecord.ID(recordName: "currentUser")
                        )
                    )
                )

                #expect(syncEngine.isRunning)
                #expect(syncEngine.lastError == nil)
                try await userDatabase.read { db in
                    try #expect(Checklist.count().fetch.one(db) == 1)
                }
                try await syncEngine.process(databaseChangesIn: .private)
                try await syncEngine.process(zoneChangesIn: .private)
            }
        }
    }

    private final class ForgettingDelegate: SQLite.Sync.Engine.Delegate {
        func account(
            changed changeType: CKSyncEngine.Event.AccountChange.ChangeType,
            in local: SQLite.Sync.Engine.Local
        ) async {
            guard case .switchAccounts = changeType else { return }
            do throws(SQLite.Sync.Engine.Error) {
                try await local.forget()
                try await local.start()
            } catch {
                Issue.record(error)
            }
        }
    }

    private final class AccountChangeRecordingDelegate: SQLite.Sync.Engine.Delegate {
        let wasCalled = Atomic<Bool>(false)
        func account(
            changed changeType: CKSyncEngine.Event.AccountChange.ChangeType,
            in local: SQLite.Sync.Engine.Local
        ) async {
            wasCalled.store(true, ordering: .sequentiallyConsistent)
        }
        deinit {
            guard wasCalled.load(ordering: .sequentiallyConsistent) || Test.current == nil
            else {
                Issue.record("Delegate method 'account(changed:in:)' was not called.")
                return
            }
        }
    }

    private final class DefaultImplementationDelegate: SQLite.Sync.Engine.Delegate {}
#endif
