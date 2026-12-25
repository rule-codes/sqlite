#if SQL && CloudKit && canImport(CloudKit)
    import CloudKit
    import SQL
    import SQLite
    import SQLite_SQL
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import Testing
    import Test_Runner_Inline_Snapshot

    extension SQLite.Sync.Engine.Fixture {
        @Suite(.timeLimit(.minutes(5)))
        @MainActor
        final class `Fetched database changes`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `deleting the sync engine zone`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Checklist(id: 2, title: "Business")
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                        Reminder(id: 2, title: "Call accountant", remindersListID: 2)
                        Pin(remindersListID: 1)
                        Pin(remindersListID: 2)
                        Unsynced(id: 1)
                        Unsynced(id: 2)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                try await syncEngine.modifyRecordZones(
                    scope: .private,
                    deleting: [syncEngine.defaultZone.zoneID]
                ).notify()
                try await syncEngine.process(databaseChangesIn: .private)

                try await userDatabase.read { db in
                    try #expect(Reminder.all.fetch.all(db) == [])
                    try #expect(Checklist.all.fetch.all(db) == [])
                    try #expect(Pin.all.fetch.all(db) == [])
                    try #expect(
                        Unsynced.all.fetch.all(db) == [Unsynced(id: 1), Unsynced(id: 2)]
                    )
                }
            }

            @Test func `deleting the sync engine zone after an encrypted data reset`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Checklist(id: 2, title: "Business")
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                        Reminder(id: 2, title: "Call accountant", remindersListID: 2)
                        Pin(remindersListID: 1)
                        Pin(remindersListID: 2)
                        Unsynced(id: 1)
                        Unsynced(id: 2)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                await syncEngine
                    .handleEvent(
                        SQLite.Sync.Engine.Event.fetchedDatabaseChanges(
                            modifications: [],
                            deletions: [(syncEngine.defaultZone.zoneID, .encryptedDataReset)]
                        ),
                        syncEngine: syncEngine.private
                    )
                try await syncEngine.process(zoneChangesIn: .private)

                try await userDatabase.read { db in
                    try #expect(Reminder.count().fetch.one(db) == 2)
                    try #expect(Checklist.count().fetch.one(db) == 2)
                    try #expect(Pin.count().fetch.one(db) == 2)
                    try #expect(Unsynced.count().fetch.one(db) == 2)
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
                            recordID: CKRecord.ID(2:reminders/zone/__defaultOwner__),
                            recordType: "reminders",
                            parent: CKReference(
                              recordID: CKRecord.ID(2:remindersLists/zone/__defaultOwner__)
                            ),
                            share: nil,
                            id: 2,
                            isCompleted: 0,
                            remindersListID: 2,
                            title: "Call accountant"
                          ),
                          [2]: CKRecord(
                            recordID: CKRecord.ID(1:remindersListPrivates/zone/__defaultOwner__),
                            recordType: "remindersListPrivates",
                            parent: nil,
                            share: nil,
                            position: 0,
                            remindersListID: 1
                          ),
                          [3]: CKRecord(
                            recordID: CKRecord.ID(2:remindersListPrivates/zone/__defaultOwner__),
                            recordType: "remindersListPrivates",
                            parent: nil,
                            share: nil,
                            position: 0,
                            remindersListID: 2
                          ),
                          [4]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 1,
                            title: "Personal"
                          ),
                          [5]: CKRecord(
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
        }
    }
#endif
