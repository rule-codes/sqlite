#if CloudKit && canImport(CloudKit)
    import Cardinal
    import CloudKit
    import ISO_9075_Call_Level_Interface
    import SQL
    import SQL_Macros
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
        final class `SQLite.Fetch record zone changes`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `saves extra fields to the sync metadata`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let reminderRecord = try await syncEngine.private.database
                    .record(for: Reminder.recordID(for: 1))
                reminderRecord.set("Hello world! 🌎🌎🌎", forKey: "newField", at: now)

                try await syncEngine.modifyRecords(scope: .private, saving: [reminderRecord]).notify()

                do {
                    let lastKnownServerRecords = try await syncEngine.metadatabase.read { db in
                        try SQLite.Sync.Metadata
                            .order(by: \.recordName)
                            .select(\._lastKnownServerRecordAllFields)
                            .fetch.all(db)
                    }
                    await snapshot(as: .state) {
                        lastKnownServerRecords
                    } matches: {
                        """
                        [
                          [0]: CKRecord(
                            recordID: CKRecord.ID(1:reminders/zone/__defaultOwner__),
                            recordType: "reminders",
                            parent: CKReference(
                              recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__)
                            ),
                            share: nil,
                            id: 1,
                            isCompleted: 0,
                            newField: "Hello world! 🌎🌎🌎",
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
                        """
                    }
                }

                try await withTime(advancedBy: 1) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.isCompleted.toggle() }.execute(db)
                    }

                    try await syncEngine.process(zoneChangesIn: .private)

                    do {
                        let lastKnownServerRecords = try await syncEngine.metadatabase.read { db in
                            try SQLite.Sync.Metadata
                                .order(by: \.recordName)
                                .select(\._lastKnownServerRecordAllFields)
                                .fetch.all(db)
                        }
                        await snapshot(as: .state) {
                            lastKnownServerRecords
                        } matches: {
                            """
                            [
                              [0]: CKRecord(
                                recordID: CKRecord.ID(1:reminders/zone/__defaultOwner__),
                                recordType: "reminders",
                                parent: CKReference(
                                  recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__)
                                ),
                                share: nil,
                                id: 1,
                                isCompleted: 1,
                                newField: "Hello world! 🌎🌎🌎",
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
                            """
                        }
                    }
                }
            }

            @Test func `remote change of the parent relationship`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Checklist(id: 2, title: "Business")
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                try await withTime(advancedBy: 1) {
                    let reminderRecord = try await syncEngine.private.database
                        .record(for: Reminder.recordID(for: 1))
                    reminderRecord.set(2, forKey: "remindersListID", at: now)
                    reminderRecord.parent = CKRecord.Reference(
                        recordID: Checklist.recordID(for: 2),
                        action: .none
                    )

                    try await syncEngine.modifyRecords(scope: .private, saving: [reminderRecord]).notify()
                }

                try await withTime(advancedBy: 2) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.isCompleted.toggle() }.execute(db)
                    }
                }

                try await syncEngine.process(zoneChangesIn: .private)

                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Reminder.all
                } matches: {
                    """
                    ┌──────────────────────┐
                    │ Reminder(            │
                    │   id: 1,             │
                    │   dueDate: nil,      │
                    │   isCompleted: true, │
                    │   priority: nil,     │
                    │   title: "Get milk", │
                    │   remindersListID: 2 │
                    │ )                    │
                    └──────────────────────┘
                    """
                }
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
                            isCompleted: 1,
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

            @Test func `editing a record received from CloudKit`() async throws {
                let remindersListRecord = CKRecord(
                    recordType: Checklist.primary.name,
                    recordID: Checklist.recordID(for: 1)
                )
                remindersListRecord.set("1", forKey: "id", at: now)
                remindersListRecord.set("Personal", forKey: "title", at: now)

                try await syncEngine.modifyRecords(scope: .private, saving: [remindersListRecord]).notify()

                try await withTime(advancedBy: 1) {
                    try await userDatabase.userWrite { db in
                        try Checklist.find(1).update { $0.title = "My stuff" }.execute(db)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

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
                    SQLite.Sync.Metadata.order(by: \.recordName).select(\.recordName)
                } matches: {
                    """
                    ┌────────────────────┐
                    │ "1:remindersLists" │
                    └────────────────────┘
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
                            title: "My stuff"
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

            @Test func `receiving new records from CloudKit with the child before the parent`() async throws {
                let remindersListRecord = CKRecord(
                    recordType: Checklist.primary.name,
                    recordID: Checklist.recordID(for: 1)
                )
                remindersListRecord.set("1", forKey: "id", at: now)
                remindersListRecord.set("Personal", forKey: "title", at: now)

                let reminderRecord = CKRecord(
                    recordType: Reminder.primary.name,
                    recordID: Reminder.recordID(for: 1)
                )
                reminderRecord.set("1", forKey: "id", at: now)
                reminderRecord.set("Get milk", forKey: "title", at: now)
                reminderRecord.set("1", forKey: "remindersListID", at: now)
                reminderRecord.parent = CKRecord.Reference(
                    recordID: Checklist.recordID(for: 1),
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
                            id: "1",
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

            @Test func `deleting multiple records`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Reminder(id: 3, title: "Get milk", remindersListID: 1)
                        Checklist(id: 2, title: "Business")
                        Reminder(id: 4, title: "Call accountant", remindersListID: 2)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                try await syncEngine.modifyRecords(
                    scope: .private,
                    deleting: [
                        Checklist.recordID(for: 1),
                        Checklist.recordID(for: 2),
                        Reminder.recordID(for: 3),
                        Reminder.recordID(for: 4),
                    ]
                )
                .notify()

                try await userDatabase.read { db in
                    try #expect(Reminder.all.fetch.count(db) == 0)
                    try #expect(Checklist.all.fetch.count(db) == 0)
                }
            }

            @Test(.timeLimit(.minutes(1))) func `records fetched in a cancelled task are stored`() async throws {
                let tagRecord = CKRecord(recordType: Tag.primary.name, recordID: Tag.recordID(for: "weekend"))
                tagRecord.set("weekend", forKey: "title", at: 0)
                let syncEngine = self.syncEngine
                await Task {
                    unsafe withUnsafeCurrentTask { unsafe $0?.cancel() }
                    await syncEngine.handleEvent(
                        .fetchedRecordZoneChanges(modifications: [tagRecord], deletions: []),
                        syncEngine: syncEngine.private
                    )
                }
                .value

                try await userDatabase.read { db in
                    try #expect(Tag.all.fetch.all(db) == [Tag(title: "weekend")])
                }
            }

            @Test(.timeLimit(.minutes(1))) func `records whose write failed once are applied at the next fetch event`() async throws {
                let tagRecord = CKRecord(recordType: Tag.primary.name, recordID: Tag.recordID(for: "weekend"))
                tagRecord.set("weekend", forKey: "title", at: 0)
                _ = try await syncEngine.modifyRecords(scope: .private, saving: [tagRecord])
                try await userDatabase.userWrite { db in
                    try #sql(
                        """
                        CREATE TEMPORARY TRIGGER "failing write" BEFORE INSERT ON "tags"
                        BEGIN SELECT RAISE(ABORT, 'write failed'); END
                        """
                    )
                    .execute(db)
                }
                await syncEngine.handleEvent(
                    .fetchedRecordZoneChanges(modifications: [tagRecord], deletions: []),
                    syncEngine: syncEngine.private
                )
                try await userDatabase.read { db in
                    try #expect(Tag.all.fetch.count(db) == 0)
                }

                try await userDatabase.userWrite { db in
                    try #sql(#"DROP TRIGGER "failing write""#).execute(db)
                }
                await syncEngine.handleEvent(
                    .fetchedRecordZoneChanges(modifications: [], deletions: []),
                    syncEngine: syncEngine.private
                )
                try await userDatabase.read { db in
                    try #expect(Tag.all.fetch.all(db) == [Tag(title: "weekend")])
                }
            }

            @Test(.timeLimit(.minutes(1))) func `deletions whose write failed once are applied at the next fetch event`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Tag(title: "weekend")
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                try await userDatabase.userWrite { db in
                    try #sql(
                        """
                        CREATE TEMPORARY TRIGGER "failing write" BEFORE DELETE ON "tags"
                        BEGIN SELECT RAISE(ABORT, 'write failed'); END
                        """
                    )
                    .execute(db)
                }
                await syncEngine.handleEvent(
                    .fetchedRecordZoneChanges(
                        modifications: [],
                        deletions: [(Tag.recordID(for: "weekend"), Tag.primary.name)]
                    ),
                    syncEngine: syncEngine.private
                )
                try await userDatabase.read { db in
                    try #expect(Tag.all.fetch.count(db) == 1)
                }

                try await userDatabase.userWrite { db in
                    try #sql(#"DROP TRIGGER "failing write""#).execute(db)
                }
                await syncEngine.handleEvent(
                    .fetchedRecordZoneChanges(modifications: [], deletions: []),
                    syncEngine: syncEngine.private
                )
                try await userDatabase.read { db in
                    try #expect(Tag.all.fetch.count(db) == 0)
                }
            }

            @Test func `receiving a record with a single-field primary key`() async throws {
                let tagRecord = CKRecord(recordType: Tag.primary.name, recordID: Tag.recordID(for: "weekend"))
                tagRecord.set("weekend", forKey: "title", at: 0)
                try await syncEngine.modifyRecords(scope: .private, saving: [tagRecord]).notify()

                try await userDatabase.read { db in
                    try #expect(Tag.all.fetch.all(db) == [Tag(title: "weekend")])
                }
            }

            @Test func `renaming a primary key`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Tag(title: "weekend")
                        Checklist(id: 1, title: "Personal")
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                        Tagging(id: 1, reminderID: 1, tagID: "weekend")
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                try await withTime(advancedBy: 1) {
                    try await userDatabase.userWrite { db in
                        try Tag.find("weekend").update { $0.title = "optional" }.execute(db)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                await snapshot(as: .rows(writing: userDatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.select(\.recordName)
                } matches: {
                    """
                    ┌────────────────────┐
                    │ "1:remindersLists" │
                    │ "1:reminders"      │
                    │ "1:reminderTags"   │
                    │ "optional:tags"    │
                    └────────────────────┘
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
                            recordID: CKRecord.ID(1:reminderTags/zone/__defaultOwner__),
                            recordType: "reminderTags",
                            parent: nil,
                            share: nil,
                            id: 1,
                            reminderID: 1,
                            tagID: "optional"
                          ),
                          [1]: CKRecord(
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
                          [2]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 1,
                            title: "Personal"
                          ),
                          [3]: CKRecord(
                            recordID: CKRecord.ID(optional:tags/zone/__defaultOwner__),
                            recordType: "tags",
                            parent: nil,
                            share: nil,
                            title: "optional"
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

            @Test func `creating a tag locally, then the same tag remotely`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Tag(title: "tag")
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let tagRecord = CKRecord(
                    recordType: Tag.primary.name,
                    recordID: Tag.recordID(for: "tag")
                )
                tagRecord.set("tag", forKey: "title", at: 0)
                try await syncEngine.modifyRecords(scope: .private, saving: [tagRecord]).notify()

                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Tag.all
                } matches: {
                    """
                    ┌────────────────┐
                    │ Tag(           │
                    │   title: "tag" │
                    │ )              │
                    └────────────────┘
                    """
                }
                await snapshot(as: .rows(writing: userDatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.all
                } matches: {
                    """
                    ┌────────────────────────────────────────────────────────────┐
                    │ Metadata(                                                  │
                    │   id: ID(recordPrimaryKey: "tag", recordType: "tags"),     │
                    │   zoneName: "zone",                                        │
                    │   ownerName: "__defaultOwner__",                           │
                    │   recordName: "tag:tags",                                  │
                    │   parentRecordID: nil,                                     │
                    │   parentRecordName: nil,                                   │
                    │   lastKnownServerRecord: CKRecord(                         │
                    │     recordID: CKRecord.ID(tag:tags/zone/__defaultOwner__), │
                    │     recordType: "tags",                                    │
                    │     parent: nil,                                           │
                    │     share: nil                                             │
                    │   ),                                                       │
                    │   _lastKnownServerRecordAllFields: CKRecord(               │
                    │     recordID: CKRecord.ID(tag:tags/zone/__defaultOwner__), │
                    │     recordType: "tags",                                    │
                    │     parent: nil,                                           │
                    │     share: nil,                                            │
                    │     title: "tag"                                           │
                    │   ),                                                       │
                    │   share: nil,                                              │
                    │   _isDeleted: false,                                       │
                    │   _hasLastKnownServerRecord: true,                         │
                    │   _isShared: false,                                        │
                    │   userModificationTime: 0                                  │
                    │ )                                                          │
                    └────────────────────────────────────────────────────────────┘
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
                            recordID: CKRecord.ID(tag:tags/zone/__defaultOwner__),
                            recordType: "tags",
                            parent: nil,
                            share: nil,
                            title: "tag"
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

            @Test func `creating a tag remotely, then the same tag locally`() async throws {
                let tagRecord = CKRecord(
                    recordType: Tag.primary.name,
                    recordID: Tag.recordID(for: "tag")
                )
                tagRecord.set("tag", forKey: "title", at: 0)
                let modifications = try await syncEngine.modifyRecords(scope: .private, saving: [tagRecord])

                try await userDatabase.userWrite { db in
                    try db.seed {
                        Tag(title: "tag")
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                await modifications.notify()

                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Tag.all
                } matches: {
                    """
                    ┌────────────────┐
                    │ Tag(           │
                    │   title: "tag" │
                    │ )              │
                    └────────────────┘
                    """
                }
                await snapshot(as: .rows(writing: userDatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.all
                } matches: {
                    """
                    ┌────────────────────────────────────────────────────────────┐
                    │ Metadata(                                                  │
                    │   id: ID(recordPrimaryKey: "tag", recordType: "tags"),     │
                    │   zoneName: "zone",                                        │
                    │   ownerName: "__defaultOwner__",                           │
                    │   recordName: "tag:tags",                                  │
                    │   parentRecordID: nil,                                     │
                    │   parentRecordName: nil,                                   │
                    │   lastKnownServerRecord: CKRecord(                         │
                    │     recordID: CKRecord.ID(tag:tags/zone/__defaultOwner__), │
                    │     recordType: "tags",                                    │
                    │     parent: nil,                                           │
                    │     share: nil                                             │
                    │   ),                                                       │
                    │   _lastKnownServerRecordAllFields: CKRecord(               │
                    │     recordID: CKRecord.ID(tag:tags/zone/__defaultOwner__), │
                    │     recordType: "tags",                                    │
                    │     parent: nil,                                           │
                    │     share: nil,                                            │
                    │     title: "tag"                                           │
                    │   ),                                                       │
                    │   share: nil,                                              │
                    │   _isDeleted: false,                                       │
                    │   _hasLastKnownServerRecord: true,                         │
                    │   _isShared: false,                                        │
                    │   userModificationTime: 0                                  │
                    │ )                                                          │
                    └────────────────────────────────────────────────────────────┘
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
                            recordID: CKRecord.ID(tag:tags/zone/__defaultOwner__),
                            recordType: "tags",
                            parent: nil,
                            share: nil,
                            title: "tag"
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
                    try Tag.find("tag").update { $0.title = "weekend" }.execute(db)
                }
                try await syncEngine.process(zoneChangesIn: .private)

                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Tag.all
                } matches: {
                    """
                    ┌────────────────────┐
                    │ Tag(               │
                    │   title: "weekend" │
                    │ )                  │
                    └────────────────────┘
                    """
                }
                await snapshot(as: .rows(writing: userDatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.all
                } matches: {
                    """
                    ┌────────────────────────────────────────────────────────────────┐
                    │ Metadata(                                                      │
                    │   id: ID(recordPrimaryKey: "weekend", recordType: "tags"),     │
                    │   zoneName: "zone",                                            │
                    │   ownerName: "__defaultOwner__",                               │
                    │   recordName: "weekend:tags",                                  │
                    │   parentRecordID: nil,                                         │
                    │   parentRecordName: nil,                                       │
                    │   lastKnownServerRecord: CKRecord(                             │
                    │     recordID: CKRecord.ID(weekend:tags/zone/__defaultOwner__), │
                    │     recordType: "tags",                                        │
                    │     parent: nil,                                               │
                    │     share: nil                                                 │
                    │   ),                                                           │
                    │   _lastKnownServerRecordAllFields: CKRecord(                   │
                    │     recordID: CKRecord.ID(weekend:tags/zone/__defaultOwner__), │
                    │     recordType: "tags",                                        │
                    │     parent: nil,                                               │
                    │     share: nil,                                                │
                    │     title: "weekend"                                           │
                    │   ),                                                           │
                    │   share: nil,                                                  │
                    │   _isDeleted: false,                                           │
                    │   _hasLastKnownServerRecord: true,                             │
                    │   _isShared: false,                                            │
                    │   userModificationTime: 0                                      │
                    │ )                                                              │
                    └────────────────────────────────────────────────────────────────┘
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
                            recordID: CKRecord.ID(weekend:tags/zone/__defaultOwner__),
                            recordType: "tags",
                            parent: nil,
                            share: nil,
                            title: "weekend"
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

            @Test func `an invalid record name is rejected`() async throws {
                let error = await #expect(throws: ISO.`9075`.Failure<any Swift.Error>.self) {
                    try await self.userDatabase.userWrite { db in
                        try Tag.insert { Tag(title: "_tag") }.execute(db)
                    }
                }
                let message: String? =
                    if case .body(let body)? = error, let diagnosed = body as? ISO.`9075`.Error { SQLite.Error(diagnosed).message } else { nil }
                #expect(message == SQLite.Sync.Engine.Abort.name)
            }

            @Test func `syncing an invalid record ID`() async throws {
                let record = CKRecord(recordType: "foo", recordID: CKRecord.ID(recordName: "bar"))
                try await syncEngine.modifyRecords(scope: .private, saving: [record]).notify()
            }
        }
    }
#endif
