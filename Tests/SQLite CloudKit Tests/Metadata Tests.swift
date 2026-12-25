#if SQL && CloudKit && canImport(CloudKit)
    import CloudKit
    import Foundation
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
        final class `Sync metadata`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `the parent record name updates after moving a reminder to a different list`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Checklist(id: 2, title: "Work")
                        Reminder(id: 1, title: "Groceries", remindersListID: 1)
                    }
                }

                try await syncEngine.process(zoneChangesIn: .private)

                try await withTime(advancedBy: 60) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1)
                            .update { $0.remindersListID = 2 }
                            .execute(db)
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
                    │   title: "Groceries", │
                    │   remindersListID: 2  │
                    │ )                     │
                    └───────────────────────┘
                    """
                }
                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.select { ($0.name, $0.lineage) }
                } matches: {
                    """
                    ┌────────────────────┬────────────────────┐
                    │ "1:remindersLists" │ nil                │
                    │ "2:remindersLists" │ nil                │
                    │ "1:reminders"      │ "2:remindersLists" │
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
                            isCompleted: 0,
                            remindersListID: 2,
                            title: "Groceries"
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
                            title: "Work"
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

            @Test func `records with multiple foreign keys have no parent record`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Reminder(id: 1, title: "Groceries", remindersListID: 1)
                        Tag(title: "weekend")
                        Tagging(id: 1, reminderID: 1, tagID: "weekend")
                    }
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
                            recordID: CKRecord.ID(1:reminderTags/zone/__defaultOwner__),
                            recordType: "reminderTags",
                            parent: nil,
                            share: nil,
                            id: 1,
                            reminderID: 1,
                            tagID: "weekend"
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
                            title: "Groceries"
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

                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.order(by: \.name).select { ($0.name, $0.lineage) }
                } matches: {
                    """
                    ┌────────────────────┬────────────────────┐
                    │ "1:reminderTags"   │ nil                │
                    │ "1:reminders"      │ "1:remindersLists" │
                    │ "1:remindersLists" │ nil                │
                    │ "weekend:tags"     │ nil                │
                    └────────────────────┴────────────────────┘
                    """
                }
            }

            @Test func `metadata fields`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Checklist(id: 2, title: "Business")
                        Reminder(id: 1, title: "Groceries", remindersListID: 1)
                        Reminder(id: 2, title: "Take a walk", remindersListID: 1)
                        Reminder(id: 3, title: "Call accountant", remindersListID: 2)
                        Tag(title: "weekend")
                        Tag(title: "optional")
                        Tagging(id: 1, reminderID: 1, tagID: "weekend")
                        Tagging(id: 2, reminderID: 2, tagID: "weekend")
                        Tagging(id: 3, reminderID: 3, tagID: "optional")
                    }
                }

                try await syncEngine.process(zoneChangesIn: .private)

                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.order(by: \.name)
                } matches: {
                    """
                    ┌─────────────────────────────────────────────────────────────────────┐
                    │ Metadata(                                                           │
                    │   id: ID(key: "1", type: "reminderTags"),                           │
                    │   zone: "zone",                                                     │
                    │   owner: "__defaultOwner__",                                        │
                    │   name: "1:reminderTags",                                           │
                    │   parent: nil,                                                      │
                    │   lineage: nil,                                                     │
                    │   server: CKRecord(                                                 │
                    │     recordID: CKRecord.ID(1:reminderTags/zone/__defaultOwner__),    │
                    │     recordType: "reminderTags",                                     │
                    │     parent: nil,                                                    │
                    │     share: nil                                                      │
                    │   ),                                                                │
                    │   _lastKnownServerRecordAllFields: CKRecord(                        │
                    │     recordID: CKRecord.ID(1:reminderTags/zone/__defaultOwner__),    │
                    │     recordType: "reminderTags",                                     │
                    │     parent: nil,                                                    │
                    │     share: nil,                                                     │
                    │     id: 1,                                                          │
                    │     reminderID: 1,                                                  │
                    │     tagID: "weekend"                                                │
                    │   ),                                                                │
                    │   share: nil,                                                       │
                    │   _isDeleted: false,                                                │
                    │   _hasLastKnownServerRecord: true,                                  │
                    │   _isShared: false,                                                 │
                    │   userModificationTime: 0                                           │
                    │ )                                                                   │
                    ├─────────────────────────────────────────────────────────────────────┤
                    │ Metadata(                                                           │
                    │   id: ID(key: "1", type: "reminders"),                              │
                    │   zone: "zone",                                                     │
                    │   owner: "__defaultOwner__",                                        │
                    │   name: "1:reminders",                                              │
                    │   parent: Parent(key: "1", type: "remindersLists"),                 │
                    │   lineage: "1:remindersLists",                                      │
                    │   server: CKRecord(                                                 │
                    │     recordID: CKRecord.ID(1:reminders/zone/__defaultOwner__),       │
                    │     recordType: "reminders",                                        │
                    │     parent: CKReference(                                            │
                    │       recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__) │
                    │     ),                                                              │
                    │     share: nil                                                      │
                    │   ),                                                                │
                    │   _lastKnownServerRecordAllFields: CKRecord(                        │
                    │     recordID: CKRecord.ID(1:reminders/zone/__defaultOwner__),       │
                    │     recordType: "reminders",                                        │
                    │     parent: CKReference(                                            │
                    │       recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__) │
                    │     ),                                                              │
                    │     share: nil,                                                     │
                    │     id: 1,                                                          │
                    │     isCompleted: 0,                                                 │
                    │     remindersListID: 1,                                             │
                    │     title: "Groceries"                                              │
                    │   ),                                                                │
                    │   share: nil,                                                       │
                    │   _isDeleted: false,                                                │
                    │   _hasLastKnownServerRecord: true,                                  │
                    │   _isShared: false,                                                 │
                    │   userModificationTime: 0                                           │
                    │ )                                                                   │
                    ├─────────────────────────────────────────────────────────────────────┤
                    │ Metadata(                                                           │
                    │   id: ID(key: "1", type: "remindersLists"),                         │
                    │   zone: "zone",                                                     │
                    │   owner: "__defaultOwner__",                                        │
                    │   name: "1:remindersLists",                                         │
                    │   parent: nil,                                                      │
                    │   lineage: nil,                                                     │
                    │   server: CKRecord(                                                 │
                    │     recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),  │
                    │     recordType: "remindersLists",                                   │
                    │     parent: nil,                                                    │
                    │     share: nil                                                      │
                    │   ),                                                                │
                    │   _lastKnownServerRecordAllFields: CKRecord(                        │
                    │     recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),  │
                    │     recordType: "remindersLists",                                   │
                    │     parent: nil,                                                    │
                    │     share: nil,                                                     │
                    │     id: 1,                                                          │
                    │     title: "Personal"                                               │
                    │   ),                                                                │
                    │   share: nil,                                                       │
                    │   _isDeleted: false,                                                │
                    │   _hasLastKnownServerRecord: true,                                  │
                    │   _isShared: false,                                                 │
                    │   userModificationTime: 0                                           │
                    │ )                                                                   │
                    ├─────────────────────────────────────────────────────────────────────┤
                    │ Metadata(                                                           │
                    │   id: ID(key: "2", type: "reminderTags"),                           │
                    │   zone: "zone",                                                     │
                    │   owner: "__defaultOwner__",                                        │
                    │   name: "2:reminderTags",                                           │
                    │   parent: nil,                                                      │
                    │   lineage: nil,                                                     │
                    │   server: CKRecord(                                                 │
                    │     recordID: CKRecord.ID(2:reminderTags/zone/__defaultOwner__),    │
                    │     recordType: "reminderTags",                                     │
                    │     parent: nil,                                                    │
                    │     share: nil                                                      │
                    │   ),                                                                │
                    │   _lastKnownServerRecordAllFields: CKRecord(                        │
                    │     recordID: CKRecord.ID(2:reminderTags/zone/__defaultOwner__),    │
                    │     recordType: "reminderTags",                                     │
                    │     parent: nil,                                                    │
                    │     share: nil,                                                     │
                    │     id: 2,                                                          │
                    │     reminderID: 2,                                                  │
                    │     tagID: "weekend"                                                │
                    │   ),                                                                │
                    │   share: nil,                                                       │
                    │   _isDeleted: false,                                                │
                    │   _hasLastKnownServerRecord: true,                                  │
                    │   _isShared: false,                                                 │
                    │   userModificationTime: 0                                           │
                    │ )                                                                   │
                    ├─────────────────────────────────────────────────────────────────────┤
                    │ Metadata(                                                           │
                    │   id: ID(key: "2", type: "reminders"),                              │
                    │   zone: "zone",                                                     │
                    │   owner: "__defaultOwner__",                                        │
                    │   name: "2:reminders",                                              │
                    │   parent: Parent(key: "1", type: "remindersLists"),                 │
                    │   lineage: "1:remindersLists",                                      │
                    │   server: CKRecord(                                                 │
                    │     recordID: CKRecord.ID(2:reminders/zone/__defaultOwner__),       │
                    │     recordType: "reminders",                                        │
                    │     parent: CKReference(                                            │
                    │       recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__) │
                    │     ),                                                              │
                    │     share: nil                                                      │
                    │   ),                                                                │
                    │   _lastKnownServerRecordAllFields: CKRecord(                        │
                    │     recordID: CKRecord.ID(2:reminders/zone/__defaultOwner__),       │
                    │     recordType: "reminders",                                        │
                    │     parent: CKReference(                                            │
                    │       recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__) │
                    │     ),                                                              │
                    │     share: nil,                                                     │
                    │     id: 2,                                                          │
                    │     isCompleted: 0,                                                 │
                    │     remindersListID: 1,                                             │
                    │     title: "Take a walk"                                            │
                    │   ),                                                                │
                    │   share: nil,                                                       │
                    │   _isDeleted: false,                                                │
                    │   _hasLastKnownServerRecord: true,                                  │
                    │   _isShared: false,                                                 │
                    │   userModificationTime: 0                                           │
                    │ )                                                                   │
                    ├─────────────────────────────────────────────────────────────────────┤
                    │ Metadata(                                                           │
                    │   id: ID(key: "2", type: "remindersLists"),                         │
                    │   zone: "zone",                                                     │
                    │   owner: "__defaultOwner__",                                        │
                    │   name: "2:remindersLists",                                         │
                    │   parent: nil,                                                      │
                    │   lineage: nil,                                                     │
                    │   server: CKRecord(                                                 │
                    │     recordID: CKRecord.ID(2:remindersLists/zone/__defaultOwner__),  │
                    │     recordType: "remindersLists",                                   │
                    │     parent: nil,                                                    │
                    │     share: nil                                                      │
                    │   ),                                                                │
                    │   _lastKnownServerRecordAllFields: CKRecord(                        │
                    │     recordID: CKRecord.ID(2:remindersLists/zone/__defaultOwner__),  │
                    │     recordType: "remindersLists",                                   │
                    │     parent: nil,                                                    │
                    │     share: nil,                                                     │
                    │     id: 2,                                                          │
                    │     title: "Business"                                               │
                    │   ),                                                                │
                    │   share: nil,                                                       │
                    │   _isDeleted: false,                                                │
                    │   _hasLastKnownServerRecord: true,                                  │
                    │   _isShared: false,                                                 │
                    │   userModificationTime: 0                                           │
                    │ )                                                                   │
                    ├─────────────────────────────────────────────────────────────────────┤
                    │ Metadata(                                                           │
                    │   id: ID(key: "3", type: "reminderTags"),                           │
                    │   zone: "zone",                                                     │
                    │   owner: "__defaultOwner__",                                        │
                    │   name: "3:reminderTags",                                           │
                    │   parent: nil,                                                      │
                    │   lineage: nil,                                                     │
                    │   server: CKRecord(                                                 │
                    │     recordID: CKRecord.ID(3:reminderTags/zone/__defaultOwner__),    │
                    │     recordType: "reminderTags",                                     │
                    │     parent: nil,                                                    │
                    │     share: nil                                                      │
                    │   ),                                                                │
                    │   _lastKnownServerRecordAllFields: CKRecord(                        │
                    │     recordID: CKRecord.ID(3:reminderTags/zone/__defaultOwner__),    │
                    │     recordType: "reminderTags",                                     │
                    │     parent: nil,                                                    │
                    │     share: nil,                                                     │
                    │     id: 3,                                                          │
                    │     reminderID: 3,                                                  │
                    │     tagID: "optional"                                               │
                    │   ),                                                                │
                    │   share: nil,                                                       │
                    │   _isDeleted: false,                                                │
                    │   _hasLastKnownServerRecord: true,                                  │
                    │   _isShared: false,                                                 │
                    │   userModificationTime: 0                                           │
                    │ )                                                                   │
                    ├─────────────────────────────────────────────────────────────────────┤
                    │ Metadata(                                                           │
                    │   id: ID(key: "3", type: "reminders"),                              │
                    │   zone: "zone",                                                     │
                    │   owner: "__defaultOwner__",                                        │
                    │   name: "3:reminders",                                              │
                    │   parent: Parent(key: "2", type: "remindersLists"),                 │
                    │   lineage: "2:remindersLists",                                      │
                    │   server: CKRecord(                                                 │
                    │     recordID: CKRecord.ID(3:reminders/zone/__defaultOwner__),       │
                    │     recordType: "reminders",                                        │
                    │     parent: CKReference(                                            │
                    │       recordID: CKRecord.ID(2:remindersLists/zone/__defaultOwner__) │
                    │     ),                                                              │
                    │     share: nil                                                      │
                    │   ),                                                                │
                    │   _lastKnownServerRecordAllFields: CKRecord(                        │
                    │     recordID: CKRecord.ID(3:reminders/zone/__defaultOwner__),       │
                    │     recordType: "reminders",                                        │
                    │     parent: CKReference(                                            │
                    │       recordID: CKRecord.ID(2:remindersLists/zone/__defaultOwner__) │
                    │     ),                                                              │
                    │     share: nil,                                                     │
                    │     id: 3,                                                          │
                    │     isCompleted: 0,                                                 │
                    │     remindersListID: 2,                                             │
                    │     title: "Call accountant"                                        │
                    │   ),                                                                │
                    │   share: nil,                                                       │
                    │   _isDeleted: false,                                                │
                    │   _hasLastKnownServerRecord: true,                                  │
                    │   _isShared: false,                                                 │
                    │   userModificationTime: 0                                           │
                    │ )                                                                   │
                    ├─────────────────────────────────────────────────────────────────────┤
                    │ Metadata(                                                           │
                    │   id: ID(key: "optional", type: "tags"),                            │
                    │   zone: "zone",                                                     │
                    │   owner: "__defaultOwner__",                                        │
                    │   name: "optional:tags",                                            │
                    │   parent: nil,                                                      │
                    │   lineage: nil,                                                     │
                    │   server: CKRecord(                                                 │
                    │     recordID: CKRecord.ID(optional:tags/zone/__defaultOwner__),     │
                    │     recordType: "tags",                                             │
                    │     parent: nil,                                                    │
                    │     share: nil                                                      │
                    │   ),                                                                │
                    │   _lastKnownServerRecordAllFields: CKRecord(                        │
                    │     recordID: CKRecord.ID(optional:tags/zone/__defaultOwner__),     │
                    │     recordType: "tags",                                             │
                    │     parent: nil,                                                    │
                    │     share: nil,                                                     │
                    │     title: "optional"                                               │
                    │   ),                                                                │
                    │   share: nil,                                                       │
                    │   _isDeleted: false,                                                │
                    │   _hasLastKnownServerRecord: true,                                  │
                    │   _isShared: false,                                                 │
                    │   userModificationTime: 0                                           │
                    │ )                                                                   │
                    ├─────────────────────────────────────────────────────────────────────┤
                    │ Metadata(                                                           │
                    │   id: ID(key: "weekend", type: "tags"),                             │
                    │   zone: "zone",                                                     │
                    │   owner: "__defaultOwner__",                                        │
                    │   name: "weekend:tags",                                             │
                    │   parent: nil,                                                      │
                    │   lineage: nil,                                                     │
                    │   server: CKRecord(                                                 │
                    │     recordID: CKRecord.ID(weekend:tags/zone/__defaultOwner__),      │
                    │     recordType: "tags",                                             │
                    │     parent: nil,                                                    │
                    │     share: nil                                                      │
                    │   ),                                                                │
                    │   _lastKnownServerRecordAllFields: CKRecord(                        │
                    │     recordID: CKRecord.ID(weekend:tags/zone/__defaultOwner__),      │
                    │     recordType: "tags",                                             │
                    │     parent: nil,                                                    │
                    │     share: nil,                                                     │
                    │     title: "weekend"                                                │
                    │   ),                                                                │
                    │   share: nil,                                                       │
                    │   _isDeleted: false,                                                │
                    │   _hasLastKnownServerRecord: true,                                  │
                    │   _isShared: false,                                                 │
                    │   userModificationTime: 0                                           │
                    │ )                                                                   │
                    └─────────────────────────────────────────────────────────────────────┘
                    """
                }
            }

            @Test func `joining a table to its metadata`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Checklist(id: 2, title: "Work")
                        Reminder(id: 1, title: "Groceries", remindersListID: 1)
                    }
                }

                try await syncEngine.process(zoneChangesIn: .private)

                await snapshot(as: .rows(writing: userDatabase.database, drawing: State.draw)) {
                    Checklist.join(SQLite.Sync.Metadata.all) { $0.syncMetadataID.eq($1.id) }
                } matches: {
                    """
                    ┌─────────────────────┬────────────────────────────────────────────────────────────────────┐
                    │ Checklist(          │ Metadata(                                                          │
                    │   id: 1,            │   id: ID(key: "1", type: "remindersLists"),                        │
                    │   title: "Personal" │   zone: "zone",                                                    │
                    │ )                   │   owner: "__defaultOwner__",                                       │
                    │                     │   name: "1:remindersLists",                                        │
                    │                     │   parent: nil,                                                     │
                    │                     │   lineage: nil,                                                    │
                    │                     │   server: CKRecord(                                                │
                    │                     │     recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__), │
                    │                     │     recordType: "remindersLists",                                  │
                    │                     │     parent: nil,                                                   │
                    │                     │     share: nil                                                     │
                    │                     │   ),                                                               │
                    │                     │   _lastKnownServerRecordAllFields: CKRecord(                       │
                    │                     │     recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__), │
                    │                     │     recordType: "remindersLists",                                  │
                    │                     │     parent: nil,                                                   │
                    │                     │     share: nil,                                                    │
                    │                     │     id: 1,                                                         │
                    │                     │     title: "Personal"                                              │
                    │                     │   ),                                                               │
                    │                     │   share: nil,                                                      │
                    │                     │   _isDeleted: false,                                               │
                    │                     │   _hasLastKnownServerRecord: true,                                 │
                    │                     │   _isShared: false,                                                │
                    │                     │   userModificationTime: 0                                          │
                    │                     │ )                                                                  │
                    ├─────────────────────┼────────────────────────────────────────────────────────────────────┤
                    │ Checklist(          │ Metadata(                                                          │
                    │   id: 2,            │   id: ID(key: "2", type: "remindersLists"),                        │
                    │   title: "Work"     │   zone: "zone",                                                    │
                    │ )                   │   owner: "__defaultOwner__",                                       │
                    │                     │   name: "2:remindersLists",                                        │
                    │                     │   parent: nil,                                                     │
                    │                     │   lineage: nil,                                                    │
                    │                     │   server: CKRecord(                                                │
                    │                     │     recordID: CKRecord.ID(2:remindersLists/zone/__defaultOwner__), │
                    │                     │     recordType: "remindersLists",                                  │
                    │                     │     parent: nil,                                                   │
                    │                     │     share: nil                                                     │
                    │                     │   ),                                                               │
                    │                     │   _lastKnownServerRecordAllFields: CKRecord(                       │
                    │                     │     recordID: CKRecord.ID(2:remindersLists/zone/__defaultOwner__), │
                    │                     │     recordType: "remindersLists",                                  │
                    │                     │     parent: nil,                                                   │
                    │                     │     share: nil,                                                    │
                    │                     │     id: 2,                                                         │
                    │                     │     title: "Work"                                                  │
                    │                     │   ),                                                               │
                    │                     │   share: nil,                                                      │
                    │                     │   _isDeleted: false,                                               │
                    │                     │   _hasLastKnownServerRecord: true,                                 │
                    │                     │   _isShared: false,                                                │
                    │                     │   userModificationTime: 0                                          │
                    │                     │ )                                                                  │
                    └─────────────────────┴────────────────────────────────────────────────────────────────────┘
                    """
                }
            }
        }

        @Suite(.timeLimit(.minutes(5)))

        @MainActor
        final class `Sync metadata observation`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            init() async throws {
                try await super.init(attachMetadatabase: true)
            }

            @Test func `observes the shared state of metadata`() async throws {
                let remindersList = Checklist(id: 1, title: "Personal")
                try await userDatabase.userWrite { db in
                    try db.seed { remindersList }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                @SQLite.Observed.All(
                    SQLite.Sync.Metadata
                        .select {
                            RecordNameAndIsShared.Columns(
                                recordName: $0.name,
                                isShared: $0.share.isNot(nil)
                            )
                        },
                    database: userDatabase.database
                )
                var rows: [RecordNameAndIsShared]
                #expect(rows == [RecordNameAndIsShared(recordName: "1:remindersLists", isShared: false)])

                _ = try await syncEngine.share(record: remindersList) { _ in }

                try await Task.sleep(for: .seconds(0.5))
                #expect(rows == [RecordNameAndIsShared(recordName: "1:remindersLists", isShared: true)])
            }

            @Test func `observes the shared state of metadata through the generated column`() async throws {
                let remindersList = Checklist(id: 1, title: "Personal")
                try await userDatabase.userWrite { db in
                    try db.seed { remindersList }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                @SQLite.Observed.All(
                    SQLite.Sync.Metadata
                        .select {
                            RecordNameAndIsShared.Columns(
                                recordName: $0.name,
                                isShared: $0.isShared
                            )
                        },
                    database: userDatabase.database
                )
                var rows: [RecordNameAndIsShared]
                #expect(rows == [RecordNameAndIsShared(recordName: "1:remindersLists", isShared: false)])

                _ = try await syncEngine.share(record: remindersList) { _ in }

                try await Task.sleep(for: .seconds(0.5))
                #expect(rows == [RecordNameAndIsShared(recordName: "1:remindersLists", isShared: true)])
            }
        }
    }

    @Selection private struct RecordNameAndIsShared: Equatable {
        let recordName: String
        let isShared: Bool
    }
#endif
