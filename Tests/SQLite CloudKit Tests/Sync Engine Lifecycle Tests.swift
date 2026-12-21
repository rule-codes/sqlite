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
        @Suite(.timeLimit(.minutes(5))) struct `Sync engine lifecycle` {
            @MainActor
            final class `Immediately started`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
                @Test func `stopping and restarting sends changes written while stopped`() async throws {
                    syncEngine.stop()

                    try await userDatabase.userWrite { db in
                        try db.seed {
                            Checklist(id: 1, title: "Personal")
                            Reminder(id: 1, title: "Get milk", remindersListID: 1)
                        }
                    }

                    try await Task.sleep(for: .seconds(1))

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
                        │   lastKnownServerRecord: nil,                                                              │
                        │   _lastKnownServerRecordAllFields: nil,                                                    │
                        │   share: nil,                                                                              │
                        │   _isDeleted: false,                                                                       │
                        │   _hasLastKnownServerRecord: false,                                                        │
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
                            storage: []
                          ),
                          sharedCloudDatabase: Database(
                            databaseScope: .shared,
                            storage: []
                          )
                        )
                        """
                    }

                    try await syncEngine.start()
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

                @Test func `a list deleted while stopped is deleted from CloudKit on restart`() async throws {
                    try await userDatabase.userWrite { db in
                        try db.seed {
                            Checklist(id: 1, title: "Personal")
                        }
                    }
                    try await syncEngine.process(zoneChangesIn: .private)

                    syncEngine.stop()

                    try await userDatabase.userWrite { db in
                        try Checklist.find(1).delete().execute(db)
                    }

                    try await Task.sleep(for: .seconds(1))

                    try await syncEngine.start()
                    try await syncEngine.process(databaseChangesIn: .private)
                    try await syncEngine.process(zoneChangesIn: .private)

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

                // swift-linter:disable:next untyped throws
                // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
                private func relaunch() async throws {
                    syncEngine.private.state.removeAll()
                    syncEngine.stop()
                    try await syncEngine.start()
                    try await syncEngine.process(databaseChangesIn: .private)
                }

                // swift-linter:disable:next untyped throws
                // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
                private func changes() async throws -> [SQLite.Sync.Change] {
                    try await syncEngine.metadatabase.read { db in try SQLite.Sync.Change.all.fetch.all(db) }
                }

                @Test func `a write, an edit and a delete survive a quit before the engine saved its state`() async throws {
                    try await userDatabase.userWrite { db in
                        try db.seed {
                            Checklist(id: 1, title: "Personal")
                            Checklist(id: 2, title: "Work")
                        }
                    }
                    try await relaunch()
                    try await syncEngine.process(zoneChangesIn: .private)
                    #expect(try await changes().isEmpty)

                    try await withTime(advancedBy: 1) {
                        try await userDatabase.userWrite { db in
                            try Checklist.find(1).update { $0.title += "!" }.execute(db)
                            try Checklist.find(2).delete().execute(db)
                        }
                    }
                    try await relaunch()
                    try await syncEngine.process(zoneChangesIn: .private)

                    let record = try await syncEngine.private.database.record(for: Checklist.recordID(for: 1))
                    #expect(record.encryptedValues["title"] == "Personal!")
                    await #expect(throws: CKError.self) {
                        _ = try await syncEngine.private.database.record(for: Checklist.recordID(for: 2))
                    }
                    #expect(try await changes().isEmpty)
                }

                @Test func `a save that fails is sent again after a relaunch`() async throws {
                    try await userDatabase.userWrite { db in
                        try db.seed { Checklist(id: 1, title: "Personal") }
                    }
                    let id = Checklist.recordID(for: 1)
                    syncEngine.private.state.removeAll()
                    await syncEngine.handleEvent(
                        .sentRecordZoneChanges(
                            savedRecords: [],
                            failedRecordSaves: [(record: CKRecord(recordType: Checklist.primary.name, recordID: id), error: CKError(.serverRejectedRequest))],
                            deletedRecordIDs: [],
                            failedRecordDeletes: [:]
                        ),
                        syncEngine: syncEngine.private
                    )
                    #expect(try await changes().map(\.recordName) == [id.recordName])

                    try await relaunch()
                    try await syncEngine.process(zoneChangesIn: .private)
                    _ = try await syncEngine.private.database.record(for: id)
                    #expect(try await changes().isEmpty)
                }

                @Test func `an edit made while a save is under way stays unconfirmed`() async throws {
                    try await userDatabase.userWrite { db in
                        try db.seed { Checklist(id: 1, title: "Personal") }
                    }
                    let sent = try await syncEngine.send(zoneChangesIn: .private)
                    try await withTime(advancedBy: 1) {
                        try await userDatabase.userWrite { db in
                            try Checklist.find(1).update { $0.title += "!" }.execute(db)
                        }
                    }
                    await sent.receive()
                    #expect(try await changes().map(\.recordName) == [Checklist.recordID(for: 1).recordName])

                    try await relaunch()
                    try await syncEngine.process(zoneChangesIn: .private)
                    let record = try await syncEngine.private.database.record(for: Checklist.recordID(for: 1))
                    #expect(record.encryptedValues["title"] == "Personal!")
                    #expect(try await changes().isEmpty)
                }

                @Test func `a list edited while stopped is updated in CloudKit on restart`() async throws {
                    try await userDatabase.userWrite { db in
                        try db.seed {
                            Checklist(id: 1, title: "Personal")
                        }
                    }
                    try await syncEngine.process(zoneChangesIn: .private)

                    syncEngine.stop()

                    try await withTime(advancedBy: 1) {
                        try await userDatabase.userWrite { db in
                            try Checklist.find(1).update { $0.title += "!" }.execute(db)
                        }
                    }
                    try await Task.sleep(for: .seconds(0.5))

                    await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                        SQLite.Sync.Change.all
                    } matches: {
                        """
                        ┌───────────────────────────────────┐
                        │ Change(                           │
                        │   recordName: "1:remindersLists", │
                        │   zoneName: "zone",               │
                        │   ownerName: "__defaultOwner__",  │
                        │   recordType: "remindersLists",   │
                        │   isDeletion: false,              │
                        │   revision: 1                     │
                        │ )                                 │
                        └───────────────────────────────────┘
                        """
                    }
                    await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                        Checklist.all
                    } matches: {
                        """
                        ┌──────────────────────┐
                        │ Checklist(           │
                        │   id: 1,             │
                        │   title: "Personal!" │
                        │ )                    │
                        └──────────────────────┘
                        """
                    }

                    try await syncEngine.start()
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
                                recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                                recordType: "remindersLists",
                                parent: nil,
                                share: nil,
                                id: 1,
                                title: "Personal!"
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
                    await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                        SQLite.Sync.Change.all
                    } matches: {
                        """
                        (No results)
                        """
                    }
                }

                @Test func `a write to a received shared record while stopped is sent on restart`() async throws {
                    let externalZoneID = CKRecordZone.ID(
                        zoneName: "external.zone",
                        ownerName: "external.owner"
                    )
                    let externalZone = CKRecordZone(zoneID: externalZoneID)

                    let remindersListRecord = CKRecord(
                        recordType: Checklist.primary.name,
                        recordID: Checklist.recordID(for: 1, zoneID: externalZoneID)
                    )
                    remindersListRecord.set(1, forKey: "id", at: now)
                    remindersListRecord.set(false, forKey: "isCompleted", at: now)
                    remindersListRecord.set("Personal", forKey: "title", at: now)
                    let share = CKShare(
                        rootRecord: remindersListRecord,
                        shareID: CKRecord.ID(
                            recordName: "share-\(remindersListRecord.recordID.recordName)",
                            zoneID: remindersListRecord.recordID.zoneID
                        )
                    )

                    try await syncEngine.modifyRecordZones(scope: .shared, saving: [externalZone]).notify()
                    try await syncEngine.modifyRecords(
                        scope: .shared,
                        saving: [remindersListRecord, share]
                    ).notify()

                    syncEngine.stop()

                    try await withTime(advancedBy: 60) {
                        try await userDatabase.userWrite { db in
                            try db.seed {
                                Reminder(id: 1, title: "Get milk", remindersListID: 1)
                            }
                        }
                    }

                    try await Task.sleep(for: .seconds(1))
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
                        │     isCompleted: 0,                                                                        │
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
                        │   userModificationTime: 60000000000                                                        │
                        │ )                                                                                          │
                        └────────────────────────────────────────────────────────────────────────────────────────────┘
                        """
                    }

                    try await Task.sleep(for: .seconds(0.5))
                    try await syncEngine.start()
                    try await syncEngine.process(databaseChangesIn: .private)
                    try await syncEngine.process(zoneChangesIn: .shared)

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
                                isCompleted: 0,
                                title: "Personal"
                              )
                            ]
                          )
                        )
                        """
                    }
                }

                @Test func `deleting an external shared root record while stopped deletes only the share on restart`() async throws {
                    let externalZoneID = CKRecordZone.ID(
                        zoneName: "external.zone",
                        ownerName: "external.owner"
                    )
                    let externalZone = CKRecordZone(zoneID: externalZoneID)
                    try await syncEngine.modifyRecordZones(scope: .shared, saving: [externalZone]).notify()

                    let remindersListRecord = CKRecord(
                        recordType: Checklist.primary.name,
                        recordID: Checklist.recordID(for: 1, zoneID: externalZoneID)
                    )
                    remindersListRecord.set(1, forKey: "id", at: now)
                    remindersListRecord.set(false, forKey: "isCompleted", at: now)
                    remindersListRecord.set("Personal", forKey: "title", at: now)
                    let share = CKShare(
                        rootRecord: remindersListRecord,
                        shareID: CKRecord.ID(
                            recordName: "share-\(remindersListRecord.recordID.recordName)",
                            zoneID: remindersListRecord.recordID.zoneID
                        )
                    )

                    try await syncEngine.modifyRecords(
                        scope: .shared,
                        saving: [remindersListRecord, share]
                    ).notify()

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
                                isCompleted: 0,
                                title: "Personal"
                              )
                            ]
                          )
                        )
                        """
                    }

                    syncEngine.stop()

                    try await userDatabase.userWrite { db in
                        try Checklist.find(1).delete().execute(db)
                    }
                    try await Task.sleep(for: .seconds(1))

                    try await syncEngine.start()
                    try await syncEngine.process(databaseChangesIn: .private)
                    try await syncEngine.process(zoneChangesIn: .shared)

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
                                recordID: CKRecord.ID(1:remindersLists/external.zone/external.owner),
                                recordType: "remindersLists",
                                parent: nil,
                                share: CKReference(
                                  recordID: CKRecord.ID(share-1:remindersLists/external.zone/external.owner)
                                ),
                                id: 1,
                                isCompleted: 0,
                                title: "Personal"
                              )
                            ]
                          )
                        )
                        """
                    }
                }

                @Test func `deleting an owned shared record while stopped deletes it and its share on restart`() async throws {
                    let remindersList = Checklist(id: 1, title: "Personal")
                    try await userDatabase.userWrite { db in
                        try db.seed { remindersList }
                    }
                    try await syncEngine.process(zoneChangesIn: .private)

                    _ = try await syncEngine.share(record: remindersList, configure: { _ in })
                    await snapshot(as: .state) {
                        container
                    } matches: {
                        """
                        Container(
                          privateCloudDatabase: Database(
                            databaseScope: .private,
                            storage: [
                              [0]: CKRecord(
                                recordID: CKRecord.ID(share-1:remindersLists/zone/__defaultOwner__),
                                recordType: "cloudkit.share",
                                parent: nil,
                                share: nil
                              ),
                              [1]: CKRecord(
                                recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                                recordType: "remindersLists",
                                parent: nil,
                                share: CKReference(
                                  recordID: CKRecord.ID(share-1:remindersLists/zone/__defaultOwner__)
                                ),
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

                    syncEngine.stop()

                    try await userDatabase.userWrite { db in
                        try Checklist.find(1).delete().execute(db)
                    }

                    try await Task.sleep(for: .seconds(0.5))
                    try await syncEngine.start()
                    try await syncEngine.process(databaseChangesIn: .private)
                    try await syncEngine.process(zoneChangesIn: .private)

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

            @MainActor
            final class `Not started immediately`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
                init() async throws {
                    try await super.init(startImmediately: false)
                }

                @Test func `rows written before starting get metadata and are sent once started`() async throws {
                    try await userDatabase.userWrite { db in
                        try db.seed {
                            Checklist(id: 1, title: "Personal")
                            Reminder(id: 1, title: "Get milk", remindersListID: 1)
                        }
                    }
                    try await Task.sleep(for: .seconds(1))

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
                        │   lastKnownServerRecord: nil,                                                              │
                        │   _lastKnownServerRecordAllFields: nil,                                                    │
                        │   share: nil,                                                                              │
                        │   _isDeleted: false,                                                                       │
                        │   _hasLastKnownServerRecord: false,                                                        │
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
                            storage: []
                          ),
                          sharedCloudDatabase: Database(
                            databaseScope: .shared,
                            storage: []
                          )
                        )
                        """
                    }

                    try await syncEngine.start()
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
            }
        }
    }
#endif
