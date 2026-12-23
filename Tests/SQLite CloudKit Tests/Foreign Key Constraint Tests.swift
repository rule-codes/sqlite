#if CloudKit && canImport(CloudKit)
    import Cardinal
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
        final class `Foreign key constraints`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `synchronizes a child record received before its parent`() async throws {
                let remindersListRecord = CKRecord(
                    recordType: Checklist.primary.name,
                    recordID: Checklist.recordID(for: 1)
                )
                remindersListRecord.set(1, forKey: "id", at: now)
                remindersListRecord.set("Personal", forKey: "title", at: now)

                let reminderRecord = CKRecord(
                    recordType: Reminder.primary.name,
                    recordID: Reminder.recordID(for: 1)
                )
                reminderRecord.set(1, forKey: "id", at: now)
                reminderRecord.set("Get milk", forKey: "title", at: now)
                reminderRecord.set(1, forKey: "remindersListID", at: now)
                reminderRecord.parent = CKRecord.Reference(
                    record: remindersListRecord,
                    action: .none
                )

                let remindersListModification = try await syncEngine.modifyRecords(
                    scope: .private,
                    saving: [remindersListRecord]
                )
                try await syncEngine.modifyRecords(scope: .private, saving: [reminderRecord]).notify()
                await remindersListModification.notify()

                try await withTime(advancedBy: 1) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.title = "Buy milk" }.execute(db)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Reminder.all
                } matches: {
                    """
                    ┌───────────────────────┐
                    │ Reminder(             │
                    │   id: 1,              │
                    │   dueDate: nil,       │
                    │   isCompleted: false, │
                    │   priority: nil,      │
                    │   title: "Buy milk",  │
                    │   remindersListID: 1  │
                    │ )                     │
                    └───────────────────────┘
                    """
                }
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
                            title: "Buy milk"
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

            @Test func `remote creates records A, B and C, local receives A and C, remote deletes B and C`() async throws {
                let modelARecord = CKRecord(recordType: Alpha.primary.name, recordID: Alpha.recordID(for: 1))
                modelARecord.set(1, forKey: "id", at: now)
                let modelBRecord = CKRecord(recordType: Beta.primary.name, recordID: Beta.recordID(for: 1))
                modelBRecord.set(1, forKey: "id", at: now)
                modelBRecord.set(1, forKey: "modelAID", at: now)
                modelBRecord.parent = CKRecord.Reference(record: modelARecord, action: .none)
                let modelCRecord = CKRecord(recordType: Gamma.primary.name, recordID: Gamma.recordID(for: 1))
                modelCRecord.set(1, forKey: "id", at: now)
                modelCRecord.set(1, forKey: "modelBID", at: now)
                modelCRecord.parent = CKRecord.Reference(record: modelBRecord, action: .none)

                try await syncEngine.modifyRecords(scope: .private, saving: [modelARecord]).notify()
                _ = try await syncEngine.modifyRecords(scope: .private, saving: [modelBRecord])
                try await syncEngine.modifyRecords(scope: .private, saving: [modelCRecord]).notify()

                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Alpha.all
                } matches: {
                    """
                    ┌────────────────┐
                    │ Alpha(         │
                    │   id: 1,       │
                    │   count: 0,    │
                    │   isEven: true │
                    │ )              │
                    └────────────────┘
                    """
                }
                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Beta.all
                } matches: {
                    """
                    (No results)
                    """
                }
                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Gamma.all
                } matches: {
                    """
                    (No results)
                    """
                }
                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    UnsyncedRecordID.all
                } matches: {
                    """
                    ┌──────────────────────────────────────────────────────────────────────────────────┐
                    │ UnsyncedRecordID(                                                                │
                    │   recordName: "1:modelCs",                                                       │
                    │   zoneName: "zone",                                                              │
                    │   ownerName: "__defaultOwner__",                                                 │
                    │   record: CKRecord(                                                              │
                    │     recordID: CKRecord.ID(1:modelCs/zone/__defaultOwner__),                      │
                    │     recordType: "modelCs",                                                       │
                    │     parent: CKReference(recordID: CKRecord.ID(1:modelBs/zone/__defaultOwner__)), │
                    │     share: nil,                                                                  │
                    │     id: 1,                                                                       │
                    │     modelBID: 1                                                                  │
                    │   ),                                                                             │
                    │   assets: nil                                                                    │
                    │ )                                                                                │
                    └──────────────────────────────────────────────────────────────────────────────────┘
                    """
                }

                try await syncEngine.modifyRecords(
                    scope: .private,
                    deleting: [modelCRecord.recordID, modelBRecord.recordID]
                )
                .notify()

                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Alpha.all
                } matches: {
                    """
                    ┌────────────────┐
                    │ Alpha(         │
                    │   id: 1,       │
                    │   count: 0,    │
                    │   isEven: true │
                    │ )              │
                    └────────────────┘
                    """
                }
                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Beta.all
                } matches: {
                    """
                    (No results)
                    """
                }
                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Gamma.all
                } matches: {
                    """
                    (No results)
                    """
                }
                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    UnsyncedRecordID.all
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
                            recordID: CKRecord.ID(1:modelAs/zone/__defaultOwner__),
                            recordType: "modelAs",
                            parent: nil,
                            share: nil,
                            id: 1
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

            @Test func `receives a child record before its parent, then the child and parent together`() async throws {
                let remindersListRecord = CKRecord(
                    recordType: Checklist.primary.name,
                    recordID: Checklist.recordID(for: 1)
                )
                remindersListRecord.set(1, forKey: "id", at: now)
                remindersListRecord.set("Personal", forKey: "title", at: now)

                let reminderRecord = CKRecord(
                    recordType: Reminder.primary.name,
                    recordID: Reminder.recordID(for: 1)
                )
                reminderRecord.set(1, forKey: "id", at: now)
                reminderRecord.set("Get milk", forKey: "title", at: now)
                reminderRecord.set(1, forKey: "remindersListID", at: now)
                reminderRecord.parent = CKRecord.Reference(
                    record: remindersListRecord,
                    action: .none
                )

                _ = try await syncEngine.modifyRecords(scope: .private, saving: [remindersListRecord])
                try await syncEngine.modifyRecords(scope: .private, saving: [reminderRecord]).notify()
                let freshReminderRecord = try await syncEngine.private.database.record(
                    for: Reminder.recordID(for: 1)
                )
                let freshRemindersListRecord = try await syncEngine.private.database.record(
                    for: Checklist.recordID(for: 1)
                )
                try await syncEngine.modifyRecords(
                    scope: .private,
                    saving: [freshReminderRecord, freshRemindersListRecord]
                )
                .notify()

                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Reminder.all
                } matches: {
                    """
                    ┌───────────────────────┐
                    │ Reminder(             │
                    │   id: 1,              │
                    │   dueDate: nil,       │
                    │   isCompleted: false, │
                    │   priority: nil,      │
                    │   title: "Get milk",  │
                    │   remindersListID: 1  │
                    │ )                     │
                    └───────────────────────┘
                    """
                }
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

            @Test func `receives a child, relaunches, then receives the parent`() async throws {
                let remindersListRecord = CKRecord(
                    recordType: Checklist.primary.name,
                    recordID: Checklist.recordID(for: 1)
                )
                remindersListRecord.set(1, forKey: "id", at: now)
                remindersListRecord.set("Personal", forKey: "title", at: now)

                let reminderRecord = CKRecord(
                    recordType: Reminder.primary.name,
                    recordID: Reminder.recordID(for: 1)
                )
                reminderRecord.set(1, forKey: "id", at: now)
                reminderRecord.set("Get milk", forKey: "title", at: now)
                reminderRecord.set(1, forKey: "remindersListID", at: now)
                reminderRecord.parent = CKRecord.Reference(
                    recordID: Checklist.recordID(for: 1),
                    action: .none
                )

                _ = try await syncEngine.modifyRecords(scope: .private, saving: [remindersListRecord])
                try await syncEngine.modifyRecords(scope: .private, saving: [reminderRecord]).notify()

                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Reminder.all
                } matches: {
                    """
                    (No results)
                    """
                }

                let relaunchedSyncEngine = try await SQLite.Sync.Engine(
                    container: container,
                    userDatabase: userDatabase,
                    tables: syncEngine.registry,
                    files: memory,
                    now: time.callAsFunction,
                    uuid: uuid.callAsFunction,
                    clock: testClock
                )

                await relaunchedSyncEngine
                    .handleEvent(
                        .fetchedRecordZoneChanges(modifications: [remindersListRecord], deletions: []),
                        syncEngine: relaunchedSyncEngine.private
                    )

                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.order(by: \.recordName).select { ($0.recordName, $0.parentRecordName) }
                } matches: {
                    """
                    ┌────────────────────┬────────────────────┐
                    │ "1:reminders"      │ "1:remindersLists" │
                    │ "1:remindersLists" │ nil                │
                    └────────────────────┴────────────────────┘
                    """
                }
                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Reminder.all
                } matches: {
                    """
                    ┌───────────────────────┐
                    │ Reminder(             │
                    │   id: 1,              │
                    │   dueDate: nil,       │
                    │   isCompleted: false, │
                    │   priority: nil,      │
                    │   title: "Get milk",  │
                    │   remindersListID: 1  │
                    │ )                     │
                    └───────────────────────┘
                    """
                }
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

                try await withTime(advancedBy: 1) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.title = "Buy milk" }.execute(db)
                    }

                    try await relaunchedSyncEngine.process(zoneChangesIn: .private)
                }

                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Reminder.all
                } matches: {
                    """
                    ┌───────────────────────┐
                    │ Reminder(             │
                    │   id: 1,              │
                    │   dueDate: nil,       │
                    │   isCompleted: false, │
                    │   priority: nil,      │
                    │   title: "Buy milk",  │
                    │   remindersListID: 1  │
                    │ )                     │
                    └───────────────────────┘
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
                            title: "Buy milk"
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

            @Test func `changes the parent relationship to an unknown record`() async throws {
                let personalListRecord = CKRecord(
                    recordType: Checklist.primary.name,
                    recordID: Checklist.recordID(for: 1)
                )
                personalListRecord.set(1, forKey: "id", at: now)
                personalListRecord.set("Personal", forKey: "title", at: now)

                let businessListRecord = CKRecord(
                    recordType: Checklist.primary.name,
                    recordID: Checklist.recordID(for: 2)
                )
                businessListRecord.set(2, forKey: "id", at: now)
                businessListRecord.set("Business", forKey: "title", at: now)

                let reminderRecord = CKRecord(
                    recordType: Reminder.primary.name,
                    recordID: Reminder.recordID(for: 1)
                )
                reminderRecord.set(1, forKey: "id", at: now)
                reminderRecord.set("Get milk", forKey: "title", at: now)
                reminderRecord.set(1, forKey: "remindersListID", at: now)
                reminderRecord.parent = CKRecord.Reference(
                    record: personalListRecord,
                    action: .none
                )

                try await syncEngine.modifyRecords(
                    scope: .private,
                    saving: [reminderRecord, personalListRecord]
                ).notify()

                let modifications = try await withTime(advancedBy: 1) {
                    let reminderRecord = try await syncEngine.private.database.record(
                        for: Reminder.recordID(for: 1)
                    )
                    reminderRecord.set(2, forKey: "remindersListID", at: now)
                    reminderRecord.parent = CKRecord.Reference(record: businessListRecord, action: .none)

                    let modifications = try await syncEngine.modifyRecords(
                        scope: .private,
                        saving: [businessListRecord]
                    )
                    try await syncEngine.modifyRecords(scope: .private, saving: [reminderRecord]).notify()
                    return modifications
                }

                await modifications.notify()

                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.order(by: \.recordName).select { ($0.recordName, $0.parentRecordName) }
                } matches: {
                    """
                    ┌────────────────────┬────────────────────┐
                    │ "1:reminders"      │ "2:remindersLists" │
                    │ "1:remindersLists" │ nil                │
                    │ "2:remindersLists" │ nil                │
                    └────────────────────┴────────────────────┘
                    """
                }
                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Reminder.all
                } matches: {
                    """
                    ┌───────────────────────┐
                    │ Reminder(             │
                    │   id: 1,              │
                    │   dueDate: nil,       │
                    │   isCompleted: false, │
                    │   priority: nil,      │
                    │   title: "Get milk",  │
                    │   remindersListID: 2  │
                    │ )                     │
                    └───────────────────────┘
                    """
                }
                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Checklist.all
                } matches: {
                    """
                    ┌─────────────────────┐
                    │ Checklist(          │
                    │   id: 1,            │
                    │   title: "Personal" │
                    │ )                   │
                    ├─────────────────────┤
                    │ Checklist(          │
                    │   id: 2,            │
                    │   title: "Business" │
                    │ )                   │
                    └─────────────────────┘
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
                              recordID: CKRecord.ID(2:remindersLists/zone/__defaultOwner__)
                            ),
                            share: nil,
                            id: 1,
                            remindersListID: 2,
                            title: "Get milk"
                          ),
                          [1]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 1,
                            title: "Personal"
                          ),
                          [2]: CKRecord(
                            recordID: CKRecord.ID(2:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 2,
                            title: "Business"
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

            @Test func `changes the parent relationship remotely then locally`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Checklist(id: 2, title: "Business")
                        Checklist(id: 3, title: "Secret")
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let modifications = try await withTime(advancedBy: 1) {
                    let reminderRecord = try await syncEngine.private.database
                        .record(for: Reminder.recordID(for: 1))
                    reminderRecord.set(2, forKey: "remindersListID", at: now)
                    reminderRecord.parent = CKRecord.Reference(
                        recordID: Checklist.recordID(for: 2),
                        action: .none
                    )
                    return try await syncEngine.modifyRecords(scope: .private, saving: [reminderRecord])
                }

                try await withTime(advancedBy: 2) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1)
                            .update {
                                $0.title = "Buy milk"
                                $0.remindersListID = 3
                            }
                            .execute(db)
                    }
                }

                await modifications.notify()
                try await syncEngine.process(zoneChangesIn: .private)

                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.select { ($0.recordName, $0.parentRecordName) }
                } matches: {
                    """
                    ┌────────────────────┬────────────────────┐
                    │ "1:remindersLists" │ nil                │
                    │ "2:remindersLists" │ nil                │
                    │ "3:remindersLists" │ nil                │
                    │ "1:reminders"      │ "3:remindersLists" │
                    └────────────────────┴────────────────────┘
                    """
                }
                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Reminder.all
                } matches: {
                    """
                    ┌───────────────────────┐
                    │ Reminder(             │
                    │   id: 1,              │
                    │   dueDate: nil,       │
                    │   isCompleted: false, │
                    │   priority: nil,      │
                    │   title: "Buy milk",  │
                    │   remindersListID: 3  │
                    │ )                     │
                    └───────────────────────┘
                    """
                }
                let stored = await syncEngine.private.database.access { [zoneID = syncEngine.defaultZone.zoneID] in
                    $0.storage[zoneID]?.records[Reminder.recordID(for: 1)]
                }
                await snapshot(as: .state) {
                    stored
                } matches: {
                    """
                    CKRecord(
                      recordID: CKRecord.ID(1:reminders/zone/__defaultOwner__),
                      recordType: "reminders",
                      parent: CKReference(
                        recordID: CKRecord.ID(3:remindersLists/zone/__defaultOwner__)
                      ),
                      share: nil,
                      id: 1,
                      isCompleted: 0,
                      remindersListID: 3,
                      title: "Buy milk"
                    )
                    """
                }
            }

            @Test func `changes the parent relationship remotely first and locally second, sends the batch, then receives from CloudKit`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Checklist(id: 2, title: "Business")
                        Checklist(id: 3, title: "Secret")
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let modifications = try await withTime(advancedBy: 1) {
                    let reminderRecord = try await syncEngine.private.database
                        .record(for: Reminder.recordID(for: 1))
                    reminderRecord.set(2, forKey: "remindersListID", at: now)
                    reminderRecord.parent = CKRecord.Reference(
                        recordID: Checklist.recordID(for: 2),
                        action: .none
                    )
                    return try await syncEngine.modifyRecords(scope: .private, saving: [reminderRecord])
                }

                try await withTime(advancedBy: 2) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.remindersListID = 3 }.execute(db)
                    }
                }

                try await syncEngine.process(zoneChangesIn: .private)
                await modifications.notify()
                try await syncEngine.process(zoneChangesIn: .private)

                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.select { ($0.recordName, $0.parentRecordName) }
                } matches: {
                    """
                    ┌────────────────────┬────────────────────┐
                    │ "1:remindersLists" │ nil                │
                    │ "2:remindersLists" │ nil                │
                    │ "3:remindersLists" │ nil                │
                    │ "1:reminders"      │ "3:remindersLists" │
                    └────────────────────┴────────────────────┘
                    """
                }
                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Reminder.all
                } matches: {
                    """
                    ┌───────────────────────┐
                    │ Reminder(             │
                    │   id: 1,              │
                    │   dueDate: nil,       │
                    │   isCompleted: false, │
                    │   priority: nil,      │
                    │   title: "Get milk",  │
                    │   remindersListID: 3  │
                    │ )                     │
                    └───────────────────────┘
                    """
                }
                let stored = await syncEngine.private.database.access { [zoneID = syncEngine.defaultZone.zoneID] in
                    $0.storage[zoneID]?.records[Reminder.recordID(for: 1)]
                }
                await snapshot(as: .state) {
                    stored
                } matches: {
                    """
                    CKRecord(
                      recordID: CKRecord.ID(1:reminders/zone/__defaultOwner__),
                      recordType: "reminders",
                      parent: CKReference(
                        recordID: CKRecord.ID(3:remindersLists/zone/__defaultOwner__)
                      ),
                      share: nil,
                      id: 1,
                      isCompleted: 0,
                      remindersListID: 3,
                      title: "Get milk"
                    )
                    """
                }
            }

            @Test func `cascading deletes`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                        Checklist(id: 2, title: "Work")
                        Reminder(id: 2, title: "Call accountant", remindersListID: 2)
                        Checklist(id: 3, title: "Secret")
                        Reminder(id: 3, title: "Schedule secret meeting", remindersListID: 3)
                    }
                }

                try await syncEngine.process(zoneChangesIn: .private)

                try await userDatabase.userWrite { db in
                    try Checklist.where { $0.id <= 2 }.delete().execute(db)
                }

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
                            recordID: CKRecord.ID(3:reminders/zone/__defaultOwner__),
                            recordType: "reminders",
                            parent: CKReference(
                              recordID: CKRecord.ID(3:remindersLists/zone/__defaultOwner__)
                            ),
                            share: nil,
                            id: 3,
                            isCompleted: 0,
                            remindersListID: 3,
                            title: "Schedule secret meeting"
                          ),
                          [1]: CKRecord(
                            recordID: CKRecord.ID(3:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 3,
                            title: "Secret"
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

            @Test func `insert with a foreign key constraint failure`() async throws {
                await #expect(throws: (any Swift.Error).self) {
                    try await userDatabase.userWrite { db in
                        try db.seed {
                            Reminder(id: 1, title: "Get milk", remindersListID: 1)
                        }
                    }
                }
                #expect(syncEngine.private.state.pendingRecordZoneChanges.isEmpty)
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

            @Test func `batches associations`() async throws {
                let remindersListRecord = CKRecord(
                    recordType: Checklist.primary.name,
                    recordID: Checklist.recordID(for: 1)
                )
                remindersListRecord.set(1, forKey: "id", at: now)
                remindersListRecord.set("Personal", forKey: "title", at: now)
                let remindersListModification = try await syncEngine.modifyRecords(
                    scope: .private,
                    saving: [remindersListRecord]
                )

                let reminderRecords = (1...500).map { index in
                    let reminderRecord = CKRecord(
                        recordType: Reminder.primary.name,
                        recordID: Reminder.recordID(for: index)
                    )
                    reminderRecord.set(index, forKey: "id", at: now)
                    reminderRecord.set("Reminder #\(index)", forKey: "title", at: now)
                    reminderRecord.set(1, forKey: "remindersListID", at: now)
                    reminderRecord.parent = CKRecord.Reference(
                        record: remindersListRecord,
                        action: .none
                    )
                    return reminderRecord
                }

                try await syncEngine.modifyRecords(
                    scope: .private,
                    saving: Array(reminderRecords[0...100])
                ).notify()
                try await syncEngine.modifyRecords(
                    scope: .private,
                    saving: Array(reminderRecords[101...200])
                ).notify()
                try await syncEngine.modifyRecords(
                    scope: .private,
                    saving: Array(reminderRecords[201...300])
                ).notify()
                try await syncEngine.modifyRecords(
                    scope: .private,
                    saving: Array(reminderRecords[301...400])
                ).notify()
                try await syncEngine.modifyRecords(
                    scope: .private,
                    saving: Array(reminderRecords[401...499])
                ).notify()
                await remindersListModification.notify()

                try await userDatabase.read { db in
                    try #expect(Checklist.fetch.count(db) == 1)
                    try #expect(Reminder.fetch.count(db) == 500)
                }
            }
        }
    }
#endif
