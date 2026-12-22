#if CloudKit && canImport(CloudKit)
    import CloudKit
    import Foundation
    import SQL
    import SQLite
    import SQLite_SQL
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import SQL_Foundation_Integration
    import SQLite_Test
    import SQLite_Test_Support
    import Testing
    import Test_Runner_Inline_Snapshot

    extension SQLite.Sync.Engine.Fixture {
        @Suite(.timeLimit(.minutes(5)))
        @MainActor
        final class `Account lifecycle`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `forgetting keeps the rows and sends each of them again`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                await container.privateCloudDatabase.access { $0.storage = [:] }

                try await syncEngine.forget()

                #expect(!syncEngine.isRunning)
                try await userDatabase.read { db in
                    try #expect(Checklist.count().fetch.one(db) == 1)
                    try #expect(Reminder.count().fetch.one(db) == 1)
                }
                try await syncEngine.metadatabase.read { db in
                    try #expect(SQLite.Sync.Metadata.count().fetch.one(db) == 0)
                }

                try await syncEngine.start()
                try await syncEngine.process(databaseChangesIn: .private)
                try await syncEngine.process(zoneChangesIn: .private)

                let sent = await container.privateCloudDatabase.access { state in
                    state.storage.values.flatMap { $0.records.keys.map(\.recordName) }.sorted()
                }
                #expect(sent == ["1:reminders", "1:remindersLists"])
            }

            @Test func `signing out clears the user database and the metadatabase`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                        Pin(remindersListID: 1)
                        Unsynced(id: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                await signOut()

                try await userDatabase.read { db in
                    try #expect(Checklist.count().fetch.one(db) == 0)
                    try #expect(Reminder.count().fetch.one(db) == 0)
                    try #expect(Pin.count().fetch.one(db) == 0)
                    try #expect(Unsynced.count().fetch.one(db) == 1)
                }

                try await syncEngine.metadatabase.read { db in
                    try #expect(SQLite.Sync.Metadata.count().fetch.one(db) == 0)
                }
            }

            @Test func `signing in uploads local records and skips records already in CloudKit`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                await softSignOut()

                try await userDatabase.userWrite { db in
                    try db.seed {
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                    }
                }

                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.all
                } matches: {
                    """
                    ┌────────────────────────────────────────────────────────────────────────────────────────────┐
                    │ Metadata(                                                                                  │
                    │   id: ID(recordPrimaryKey: "1", recordType: "remindersLists"),                             │
                    │   zoneName: "zone",                                                                        │
                    │   ownerName: "__defaultOwner__",                                                           │
                    │   recordName: "1:remindersLists",                                                          │
                    │   parentRecordID: nil,                                                                     │
                    │   parentRecordName: nil,                                                                   │
                    │   lastKnownServerRecord: CKRecord(                                                         │
                    │     recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),                         │
                    │     recordType: "remindersLists",                                                          │
                    │     parent: nil,                                                                           │
                    │     share: nil                                                                             │
                    │   ),                                                                                       │
                    │   _lastKnownServerRecordAllFields: CKRecord(                                               │
                    │     recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),                         │
                    │     recordType: "remindersLists",                                                          │
                    │     parent: nil,                                                                           │
                    │     share: nil,                                                                            │
                    │     id: 1,                                                                                 │
                    │     title: "Personal"                                                                      │
                    │   ),                                                                                       │
                    │   share: nil,                                                                              │
                    │   _isDeleted: false,                                                                       │
                    │   _hasLastKnownServerRecord: true,                                                         │
                    │   _isShared: false,                                                                        │
                    │   userModificationTime: 0                                                                  │
                    │ )                                                                                          │
                    ├────────────────────────────────────────────────────────────────────────────────────────────┤
                    │ Metadata(                                                                                  │
                    │   id: ID(recordPrimaryKey: "1", recordType: "reminders"),                                  │
                    │   zoneName: "zone",                                                                        │
                    │   ownerName: "__defaultOwner__",                                                           │
                    │   recordName: "1:reminders",                                                               │
                    │   parentRecordID: Parent(parentRecordPrimaryKey: "1", parentRecordType: "remindersLists"), │
                    │   parentRecordName: "1:remindersLists",                                                    │
                    │   lastKnownServerRecord: nil,                                                              │
                    │   _lastKnownServerRecordAllFields: nil,                                                    │
                    │   share: nil,                                                                              │
                    │   _isDeleted: false,                                                                       │
                    │   _hasLastKnownServerRecord: false,                                                        │
                    │   _isShared: false,                                                                        │
                    │   userModificationTime: 0                                                                  │
                    │ )                                                                                          │
                    └────────────────────────────────────────────────────────────────────────────────────────────┘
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
                try await syncEngine.process(zoneChangesIn: .private)

                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.all
                } matches: {
                    """
                    ┌────────────────────────────────────────────────────────────────────────────────────────────┐
                    │ Metadata(                                                                                  │
                    │   id: ID(recordPrimaryKey: "1", recordType: "remindersLists"),                             │
                    │   zoneName: "zone",                                                                        │
                    │   ownerName: "__defaultOwner__",                                                           │
                    │   recordName: "1:remindersLists",                                                          │
                    │   parentRecordID: nil,                                                                     │
                    │   parentRecordName: nil,                                                                   │
                    │   lastKnownServerRecord: CKRecord(                                                         │
                    │     recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),                         │
                    │     recordType: "remindersLists",                                                          │
                    │     parent: nil,                                                                           │
                    │     share: nil                                                                             │
                    │   ),                                                                                       │
                    │   _lastKnownServerRecordAllFields: CKRecord(                                               │
                    │     recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),                         │
                    │     recordType: "remindersLists",                                                          │
                    │     parent: nil,                                                                           │
                    │     share: nil,                                                                            │
                    │     id: 1,                                                                                 │
                    │     title: "Personal"                                                                      │
                    │   ),                                                                                       │
                    │   share: nil,                                                                              │
                    │   _isDeleted: false,                                                                       │
                    │   _hasLastKnownServerRecord: true,                                                         │
                    │   _isShared: false,                                                                        │
                    │   userModificationTime: 0                                                                  │
                    │ )                                                                                          │
                    ├────────────────────────────────────────────────────────────────────────────────────────────┤
                    │ Metadata(                                                                                  │
                    │   id: ID(recordPrimaryKey: "1", recordType: "reminders"),                                  │
                    │   zoneName: "zone",                                                                        │
                    │   ownerName: "__defaultOwner__",                                                           │
                    │   recordName: "1:reminders",                                                               │
                    │   parentRecordID: Parent(parentRecordPrimaryKey: "1", parentRecordType: "remindersLists"), │
                    │   parentRecordName: "1:remindersLists",                                                    │
                    │   lastKnownServerRecord: CKRecord(                                                         │
                    │     recordID: CKRecord.ID(1:reminders/zone/__defaultOwner__),                              │
                    │     recordType: "reminders",                                                               │
                    │     parent: CKReference(                                                                   │
                    │       recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__)                        │
                    │     ),                                                                                     │
                    │     share: nil                                                                             │
                    │   ),                                                                                       │
                    │   _lastKnownServerRecordAllFields: CKRecord(                                               │
                    │     recordID: CKRecord.ID(1:reminders/zone/__defaultOwner__),                              │
                    │     recordType: "reminders",                                                               │
                    │     parent: CKReference(                                                                   │
                    │       recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__)                        │
                    │     ),                                                                                     │
                    │     share: nil,                                                                            │
                    │     id: 1,                                                                                 │
                    │     isCompleted: 0,                                                                        │
                    │     remindersListID: 1,                                                                    │
                    │     title: "Get milk"                                                                      │
                    │   ),                                                                                       │
                    │   share: nil,                                                                              │
                    │   _isDeleted: false,                                                                       │
                    │   _hasLastKnownServerRecord: true,                                                         │
                    │   _isShared: false,                                                                        │
                    │   userModificationTime: 0                                                                  │
                    │ )                                                                                          │
                    └────────────────────────────────────────────────────────────────────────────────────────────┘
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
                            recordID: CKRecord.ID(1:reminders/zone/__defaultOwner__),
                            recordType: "reminders",
                            parent: CKReference(
                              recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__)
                            ),
                            share: nil,
                            id: 1,
                            isCompleted: 0,
                            remindersListID: 1,
                            title: "Get milk"
                          ),
                          [1]: CKRecord(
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

            @Test func `a shared record created while soft signed out is uploaded with its metadata on sign in`() async throws {
                let externalZone = CKRecordZone(
                    zoneID: CKRecordZone.ID(
                        zoneName: "external.zone",
                        ownerName: "external.owner"
                    )
                )
                try await syncEngine.modifyRecordZones(scope: .shared, saving: [externalZone]).notify()

                let remindersListRecord = CKRecord(
                    recordType: Checklist.primary.name,
                    recordID: Checklist.recordID(for: 1, zoneID: externalZone.zoneID)
                )
                remindersListRecord.set(1, forKey: "id", at: now)
                remindersListRecord.set("Personal", forKey: "title", at: now)
                let share = CKShare(
                    rootRecord: remindersListRecord,
                    shareID: CKRecord.ID(
                        recordName: "share-\(remindersListRecord.recordID.recordName)",
                        zoneID: remindersListRecord.recordID.zoneID
                    )
                )

                _ = try await syncEngine.modifyRecords(scope: .shared, saving: [share, remindersListRecord])
                let freshShare = try #require(try await syncEngine.shared.database.record(for: share.recordID) as? CKShare)
                let freshRemindersListRecord = try await syncEngine.shared.database.record(
                    for: remindersListRecord.recordID
                )

                try await syncEngine
                    .accept(
                        ShareMetadata(
                            containerIdentifier: container.containerIdentifier!,
                            hierarchicalRootRecordID: freshRemindersListRecord.recordID,
                            rootRecord: freshRemindersListRecord,
                            share: freshShare
                        )
                    )

                await softSignOut()

                try await userDatabase.userWrite { db in
                    try db.seed {
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                    }
                }

                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.all
                } matches: {
                    """
                    ┌────────────────────────────────────────────────────────────────────────────────────────────┐
                    │ Metadata(                                                                                  │
                    │   id: ID(recordPrimaryKey: "1", recordType: "remindersLists"),                             │
                    │   zoneName: "external.zone",                                                               │
                    │   ownerName: "external.owner",                                                             │
                    │   recordName: "1:remindersLists",                                                          │
                    │   parentRecordID: nil,                                                                     │
                    │   parentRecordName: nil,                                                                   │
                    │   lastKnownServerRecord: CKRecord(                                                         │
                    │     recordID: CKRecord.ID(1:remindersLists/external.zone/external.owner),                  │
                    │     recordType: "remindersLists",                                                          │
                    │     parent: nil,                                                                           │
                    │     share: CKReference(                                                                    │
                    │       recordID: CKRecord.ID(share-1:remindersLists/external.zone/external.owner)           │
                    │     )                                                                                      │
                    │   ),                                                                                       │
                    │   _lastKnownServerRecordAllFields: CKRecord(                                               │
                    │     recordID: CKRecord.ID(1:remindersLists/external.zone/external.owner),                  │
                    │     recordType: "remindersLists",                                                          │
                    │     parent: nil,                                                                           │
                    │     share: CKReference(                                                                    │
                    │       recordID: CKRecord.ID(share-1:remindersLists/external.zone/external.owner)           │
                    │     ),                                                                                     │
                    │     id: 1,                                                                                 │
                    │     title: "Personal"                                                                      │
                    │   ),                                                                                       │
                    │   share: CKRecord(                                                                         │
                    │     recordID: CKRecord.ID(share-1:remindersLists/external.zone/external.owner),            │
                    │     recordType: "cloudkit.share",                                                          │
                    │     parent: nil,                                                                           │
                    │     share: nil                                                                             │
                    │   ),                                                                                       │
                    │   _isDeleted: false,                                                                       │
                    │   _hasLastKnownServerRecord: true,                                                         │
                    │   _isShared: true,                                                                         │
                    │   userModificationTime: 0                                                                  │
                    │ )                                                                                          │
                    ├────────────────────────────────────────────────────────────────────────────────────────────┤
                    │ Metadata(                                                                                  │
                    │   id: ID(recordPrimaryKey: "1", recordType: "reminders"),                                  │
                    │   zoneName: "external.zone",                                                               │
                    │   ownerName: "external.owner",                                                             │
                    │   recordName: "1:reminders",                                                               │
                    │   parentRecordID: Parent(parentRecordPrimaryKey: "1", parentRecordType: "remindersLists"), │
                    │   parentRecordName: "1:remindersLists",                                                    │
                    │   lastKnownServerRecord: nil,                                                              │
                    │   _lastKnownServerRecordAllFields: nil,                                                    │
                    │   share: nil,                                                                              │
                    │   _isDeleted: false,                                                                       │
                    │   _hasLastKnownServerRecord: false,                                                        │
                    │   _isShared: false,                                                                        │
                    │   userModificationTime: 0                                                                  │
                    │ )                                                                                          │
                    └────────────────────────────────────────────────────────────────────────────────────────────┘
                    """
                }
                await snapshot(as: .state) {
                    container
                } matches: {
                    """
                    Container(
                      privateCloudDatabase: Database(
                        databaseScope: .private,
                        storage: []
                      ),
                      sharedCloudDatabase: Database(
                        databaseScope: .shared,
                        storage: [
                          [0]: CKRecord(
                            recordID: CKRecord.ID(share-1:remindersLists/external.zone/external.owner),
                            recordType: "cloudkit.share",
                            parent: nil,
                            share: nil
                          ),
                          [1]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/external.zone/external.owner),
                            recordType: "remindersLists",
                            parent: nil,
                            share: CKReference(
                              recordID: CKRecord.ID(share-1:remindersLists/external.zone/external.owner)
                            ),
                            id: 1,
                            title: "Personal"
                          )
                        ]
                      )
                    )
                    """
                }

                await signIn()
                try await syncEngine.process(databaseChangesIn: .private)
                try await syncEngine.process(zoneChangesIn: .shared)

                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.all
                } matches: {
                    """
                    ┌────────────────────────────────────────────────────────────────────────────────────────────┐
                    │ Metadata(                                                                                  │
                    │   id: ID(recordPrimaryKey: "1", recordType: "remindersLists"),                             │
                    │   zoneName: "external.zone",                                                               │
                    │   ownerName: "external.owner",                                                             │
                    │   recordName: "1:remindersLists",                                                          │
                    │   parentRecordID: nil,                                                                     │
                    │   parentRecordName: nil,                                                                   │
                    │   lastKnownServerRecord: CKRecord(                                                         │
                    │     recordID: CKRecord.ID(1:remindersLists/external.zone/external.owner),                  │
                    │     recordType: "remindersLists",                                                          │
                    │     parent: nil,                                                                           │
                    │     share: CKReference(                                                                    │
                    │       recordID: CKRecord.ID(share-1:remindersLists/external.zone/external.owner)           │
                    │     )                                                                                      │
                    │   ),                                                                                       │
                    │   _lastKnownServerRecordAllFields: CKRecord(                                               │
                    │     recordID: CKRecord.ID(1:remindersLists/external.zone/external.owner),                  │
                    │     recordType: "remindersLists",                                                          │
                    │     parent: nil,                                                                           │
                    │     share: CKReference(                                                                    │
                    │       recordID: CKRecord.ID(share-1:remindersLists/external.zone/external.owner)           │
                    │     ),                                                                                     │
                    │     id: 1,                                                                                 │
                    │     title: "Personal"                                                                      │
                    │   ),                                                                                       │
                    │   share: CKRecord(                                                                         │
                    │     recordID: CKRecord.ID(share-1:remindersLists/external.zone/external.owner),            │
                    │     recordType: "cloudkit.share",                                                          │
                    │     parent: nil,                                                                           │
                    │     share: nil                                                                             │
                    │   ),                                                                                       │
                    │   _isDeleted: false,                                                                       │
                    │   _hasLastKnownServerRecord: true,                                                         │
                    │   _isShared: true,                                                                         │
                    │   userModificationTime: 0                                                                  │
                    │ )                                                                                          │
                    ├────────────────────────────────────────────────────────────────────────────────────────────┤
                    │ Metadata(                                                                                  │
                    │   id: ID(recordPrimaryKey: "1", recordType: "reminders"),                                  │
                    │   zoneName: "external.zone",                                                               │
                    │   ownerName: "external.owner",                                                             │
                    │   recordName: "1:reminders",                                                               │
                    │   parentRecordID: Parent(parentRecordPrimaryKey: "1", parentRecordType: "remindersLists"), │
                    │   parentRecordName: "1:remindersLists",                                                    │
                    │   lastKnownServerRecord: CKRecord(                                                         │
                    │     recordID: CKRecord.ID(1:reminders/external.zone/external.owner),                       │
                    │     recordType: "reminders",                                                               │
                    │     parent: CKReference(                                                                   │
                    │       recordID: CKRecord.ID(1:remindersLists/external.zone/external.owner)                 │
                    │     ),                                                                                     │
                    │     share: nil                                                                             │
                    │   ),                                                                                       │
                    │   _lastKnownServerRecordAllFields: CKRecord(                                               │
                    │     recordID: CKRecord.ID(1:reminders/external.zone/external.owner),                       │
                    │     recordType: "reminders",                                                               │
                    │     parent: CKReference(                                                                   │
                    │       recordID: CKRecord.ID(1:remindersLists/external.zone/external.owner)                 │
                    │     ),                                                                                     │
                    │     share: nil,                                                                            │
                    │     id: 1,                                                                                 │
                    │     isCompleted: 0,                                                                        │
                    │     remindersListID: 1,                                                                    │
                    │     title: "Get milk"                                                                      │
                    │   ),                                                                                       │
                    │   share: nil,                                                                              │
                    │   _isDeleted: false,                                                                       │
                    │   _hasLastKnownServerRecord: true,                                                         │
                    │   _isShared: false,                                                                        │
                    │   userModificationTime: 0                                                                  │
                    │ )                                                                                          │
                    └────────────────────────────────────────────────────────────────────────────────────────────┘
                    """
                }
                await snapshot(as: .state) {
                    container
                } matches: {
                    """
                    Container(
                      privateCloudDatabase: Database(
                        databaseScope: .private,
                        storage: []
                      ),
                      sharedCloudDatabase: Database(
                        databaseScope: .shared,
                        storage: [
                          [0]: CKRecord(
                            recordID: CKRecord.ID(share-1:remindersLists/external.zone/external.owner),
                            recordType: "cloudkit.share",
                            parent: nil,
                            share: nil
                          ),
                          [1]: CKRecord(
                            recordID: CKRecord.ID(1:reminders/external.zone/external.owner),
                            recordType: "reminders",
                            parent: CKReference(
                              recordID: CKRecord.ID(1:remindersLists/external.zone/external.owner)
                            ),
                            share: nil,
                            id: 1,
                            isCompleted: 0,
                            remindersListID: 1,
                            title: "Get milk"
                          ),
                          [2]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/external.zone/external.owner),
                            recordType: "remindersLists",
                            parent: nil,
                            share: CKReference(
                              recordID: CKRecord.ID(share-1:remindersLists/external.zone/external.owner)
                            ),
                            id: 1,
                            title: "Personal"
                          )
                        ]
                      )
                    )
                    """
                }
            }
        }

        @Suite(.timeLimit(.minutes(5)))

        @MainActor
        final class `Account lifecycle when signed out`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
            init() async throws {
                try await super.init(accountStatus: .noAccount)
            }

            @Test func `signing in uploads local records to CloudKit`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                        Pin(remindersListID: 1)
                        Unsynced(id: 1)
                    }
                }

                try await userDatabase.read { db in
                    try #expect(Checklist.count().fetch.one(db) == 1)
                    try #expect(Reminder.count().fetch.one(db) == 1)
                    try #expect(Pin.count().fetch.one(db) == 1)
                    try #expect(Unsynced.count().fetch.one(db) == 1)
                }
                try await syncEngine.metadatabase.read { db in
                    try #expect(SQLite.Sync.Metadata.count().fetch.one(db) == 3)
                }
                await snapshot(as: .state) {
                    container
                } matches: {
                    """
                    Container(
                      privateCloudDatabase: Database(
                        databaseScope: .private,
                        storage: []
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
                try await syncEngine.process(zoneChangesIn: .private)
                await snapshot(as: .state) {
                    container
                } matches: {
                    """
                    Container(
                      privateCloudDatabase: Database(
                        databaseScope: .private,
                        storage: [
                          [0]: CKRecord(
                            recordID: CKRecord.ID(1:reminders/zone/__defaultOwner__),
                            recordType: "reminders",
                            parent: CKReference(
                              recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__)
                            ),
                            share: nil,
                            id: 1,
                            isCompleted: 0,
                            remindersListID: 1,
                            title: "Get milk"
                          ),
                          [1]: CKRecord(
                            recordID: CKRecord.ID(1:remindersListPrivates/zone/__defaultOwner__),
                            recordType: "remindersListPrivates",
                            parent: nil,
                            share: nil,
                            position: 0,
                            remindersListID: 1
                          ),
                          [2]: CKRecord(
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
        final class `Account lifecycle when signed out with existing data`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
            init() async throws {
                try await super.init(
                    accountStatus: .noAccount,
                    prepareDatabase: { userDatabase in
                        try await userDatabase.write { db in
                            try db.seed {
                                Checklist(id: 1, title: "Personal")
                                Reminder(id: 1, title: "Get milk", remindersListID: 1)
                                Pin(remindersListID: 1)
                                Unsynced(id: 1)
                            }
                        }
                    }
                )
            }

            @Test func `existing data is not uploaded to CloudKit while signed out`() async {
                await snapshot(as: .rows(writing: userDatabase.database, drawing: State.draw)) {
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
                        storage: []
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
    }
#endif
