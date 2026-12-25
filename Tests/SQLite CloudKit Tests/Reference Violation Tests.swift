#if SQL && CloudKit && canImport(CloudKit)
    import Cardinal
    import CloudKit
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
        final class `Reference violations`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `moving a reminder to a list the remote deletes deletes the reminder`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Checklist(id: 2, title: "Business")
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let modifications = try await syncEngine.modifyRecords(
                    scope: .private,
                    deleting: [Checklist.recordID(for: 2)]
                )
                try await withTime(advancedBy: 1) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.remindersListID = 2 }.execute(db)
                    }
                }

                try await syncEngine.process(zoneChangesIn: .private)
                await modifications.notify()
                try await syncEngine.process(zoneChangesIn: .private)

                try await userDatabase.read { db in
                    try #expect(Reminder.find(1).fetch.count(db) == 0)
                    try #expect(Checklist.find(2).fetch.count(db) == 0)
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

                try await userDatabase.read { db in
                    try #expect(Reminder.count().fetch.one(db) == 0)
                    try #expect(
                        Checklist.all.fetch.all(db) == [
                            Checklist(id: 1, title: "Personal")
                        ]
                    )
                }
            }

            @Test func `deleting a list the remote adds a reminder to is rejected when local changes are sent first`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                try await withTime(advancedBy: 1) {
                    try await userDatabase.userWrite { db in
                        try Checklist.find(1).delete().execute(db)
                    }
                }
                let modifications = try await withTime(advancedBy: 2) {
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
                    return try await syncEngine.modifyRecords(scope: .private, saving: [reminderRecord])
                }
                try await syncEngine.process(zoneChangesIn: .private)
                await modifications.notify()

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

                try await userDatabase.read { db in
                    try #expect(
                        Reminder.all.fetch.all(db) == [Reminder(id: 1, title: "Get milk", remindersListID: 1)]
                    )
                    try #expect(
                        Checklist.all.fetch.all(db) == [Checklist(id: 1, title: "Personal")]
                    )
                }
            }

            @Test func `deleting a list the remote adds a reminder to is rejected when remote changes arrive first`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                try await withTime(advancedBy: 1) {
                    try await userDatabase.userWrite { db in
                        try Checklist.find(1).delete().execute(db)
                    }
                }
                let modifications = try await withTime(advancedBy: 2) {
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
                    return try await syncEngine.modifyRecords(scope: .private, saving: [reminderRecord])
                }
                await modifications.notify()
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

                try await userDatabase.read { db in
                    try #expect(
                        Reminder.all.fetch.all(db) == [Reminder(id: 1, title: "Get milk", remindersListID: 1)]
                    )
                    try #expect(
                        Checklist.all.fetch.all(db) == [Checklist(id: 1, title: "Personal")]
                    )
                }
            }

            @Test func `moving a child to a parent the remote deletes sets the reference to null`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Parent(id: 1)
                        Parent(id: 2)
                        Nulling(id: 1, parentID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let modifications = try await syncEngine.modifyRecords(
                    scope: .private,
                    deleting: [Parent.recordID(for: 2)]
                )
                try await withTime(advancedBy: 1) {
                    try await userDatabase.userWrite { db in
                        try Nulling.find(1).update { $0.parentID = #bind(2) }.execute(db)
                    }
                }
                try await withTime(advancedBy: 2) {
                    try await syncEngine.process(zoneChangesIn: .private)
                    await modifications.notify()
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
                                recordID: CKRecord.ID(1:childWithOnDeleteSetNulls/zone/__defaultOwner__),
                                recordType: "childWithOnDeleteSetNulls",
                                parent: nil,
                                share: nil,
                                id: 1
                              ),
                              [1]: CKRecord(
                                recordID: CKRecord.ID(1:parents/zone/__defaultOwner__),
                                recordType: "parents",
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
                    await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                        Nulling.all
                    } matches: {
                        """
                        ┌─────────────────┐
                        │ Nulling(        │
                        │   id: 1,        │
                        │   parentID: nil │
                        │ )               │
                        └─────────────────┘
                        """
                    }
                    await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                        Parent.all
                    } matches: {
                        """
                        ┌─────────┐
                        │ Parent( │
                        │   id: 1 │
                        │ )       │
                        └─────────┘
                        """
                    }
                }
            }

            @Test func `moving a child to a parent the remote deletes sets the reference to its default`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Parent(id: 0)
                        Parent(id: 1)
                        Parent(id: 2)
                        Defaulting(id: 1, parentID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let modifications = try await syncEngine.modifyRecords(
                    scope: .private,
                    deleting: [Parent.recordID(for: 2)]
                )
                try await withTime(advancedBy: 1) {
                    try await userDatabase.userWrite { db in
                        try Defaulting.find(1).update { $0.parentID = 2 }.execute(db)
                    }
                }
                try await withTime(advancedBy: 2) {
                    try await syncEngine.process(zoneChangesIn: .private)
                    await modifications.notify()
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
                                recordID: CKRecord.ID(1:childWithOnDeleteSetDefaults/zone/__defaultOwner__),
                                recordType: "childWithOnDeleteSetDefaults",
                                parent: CKReference(
                                  recordID: CKRecord.ID(0:parents/zone/__defaultOwner__)
                                ),
                                share: nil,
                                id: 1,
                                parentID: 0
                              ),
                              [1]: CKRecord(
                                recordID: CKRecord.ID(0:parents/zone/__defaultOwner__),
                                recordType: "parents",
                                parent: nil,
                                share: nil,
                                id: 0
                              ),
                              [2]: CKRecord(
                                recordID: CKRecord.ID(1:parents/zone/__defaultOwner__),
                                recordType: "parents",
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
                    try await userDatabase.read { db in
                        try #expect(
                            Defaulting.all.fetch.all(db) == [
                                Defaulting(id: 1, parentID: 0)
                            ]
                        )
                        try #expect(
                            Parent.all.fetch.all(db) == [Parent(id: 0), Parent(id: 1)]
                        )
                    }
                }
            }
        }
    }
#endif
