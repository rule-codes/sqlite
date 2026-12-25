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
    import Time

    enum Arrival: CaseIterable, Sendable {
        case fetchThenSend
        case sendThenFetch
    }

    struct Edits: Sendable {
        let local: Int64
        let other: Int64

        static let all = [Edits(local: 60, other: 30), Edits(local: 30, other: 60), Edits(local: 30, other: 30)]

        var isLocalLater: Bool { local > other }
    }

    extension SQLite.Sync.Engine.Fixture {
        @Suite(.timeLimit(.minutes(5)))
        @MainActor
        final class `Merge conflicts`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `merge when the client record was updated before the server record`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "")
                        Reminder(id: 1, title: "", remindersListID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                await snapshot(as: .state(timestamps: true)) {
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
                            dueDate🗓️: 0,
                            id: 1,
                            id🗓️: 0,
                            isCompleted: 0,
                            isCompleted🗓️: 0,
                            priority🗓️: 0,
                            remindersListID: 1,
                            remindersListID🗓️: 0,
                            title: "",
                            title🗓️: 0,
                            🗓️: 0
                          ),
                          [1]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 1,
                            id🗓️: 0,
                            title: "",
                            title🗓️: 0,
                            🗓️: 0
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

                let record = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))
                record.set("Buy milk", forKey: "title", at: 60_000_000_000)
                let modificationCallback = try await syncEngine.modifyRecords(scope: .private, saving: [record])

                try await withTime(advancedBy: 30) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.isCompleted = true }.execute(db)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                await snapshot(as: .state(timestamps: true)) {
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
                            dueDate🗓️: 0,
                            id: 1,
                            id🗓️: 0,
                            isCompleted: 0,
                            isCompleted🗓️: 0,
                            priority🗓️: 0,
                            remindersListID: 1,
                            remindersListID🗓️: 0,
                            title: "Buy milk",
                            title🗓️: 60000000000,
                            🗓️: 60000000000
                          ),
                          [1]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 1,
                            id🗓️: 0,
                            title: "",
                            title🗓️: 0,
                            🗓️: 0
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

                try await syncEngine.process(zoneChangesIn: .private)
                await modificationCallback.notify()

                await snapshot(as: .state(timestamps: true)) {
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
                            dueDate🗓️: 0,
                            id: 1,
                            id🗓️: 0,
                            isCompleted: 1,
                            isCompleted🗓️: 30000000000,
                            priority🗓️: 0,
                            remindersListID: 1,
                            remindersListID🗓️: 0,
                            title: "Buy milk",
                            title🗓️: 60000000000,
                            🗓️: 60000000000
                          ),
                          [1]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 1,
                            id🗓️: 0,
                            title: "",
                            title🗓️: 0,
                            🗓️: 0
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

            @Test func `merge when the server record was updated before the client record`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "")
                        Reminder(id: 1, title: "", remindersListID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                await snapshot(as: .state(timestamps: true)) {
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
                            dueDate🗓️: 0,
                            id: 1,
                            id🗓️: 0,
                            isCompleted: 0,
                            isCompleted🗓️: 0,
                            priority🗓️: 0,
                            remindersListID: 1,
                            remindersListID🗓️: 0,
                            title: "",
                            title🗓️: 0,
                            🗓️: 0
                          ),
                          [1]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 1,
                            id🗓️: 0,
                            title: "",
                            title🗓️: 0,
                            🗓️: 0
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

                let record = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))
                record.set("Buy milk", forKey: "title", at: 30_000_000_000)
                let modificationCallback = try await syncEngine.modifyRecords(scope: .private, saving: [record])

                try await withTime(advancedBy: 60) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.isCompleted = true }.execute(db)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                await snapshot(as: .state(timestamps: true)) {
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
                            dueDate🗓️: 0,
                            id: 1,
                            id🗓️: 0,
                            isCompleted: 0,
                            isCompleted🗓️: 0,
                            priority🗓️: 0,
                            remindersListID: 1,
                            remindersListID🗓️: 0,
                            title: "Buy milk",
                            title🗓️: 30000000000,
                            🗓️: 30000000000
                          ),
                          [1]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 1,
                            id🗓️: 0,
                            title: "",
                            title🗓️: 0,
                            🗓️: 0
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

                try await syncEngine.process(zoneChangesIn: .private)
                await modificationCallback.notify()

                await snapshot(as: .state(timestamps: true)) {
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
                            dueDate🗓️: 0,
                            id: 1,
                            id🗓️: 0,
                            isCompleted: 1,
                            isCompleted🗓️: 60000000000,
                            priority🗓️: 0,
                            remindersListID: 1,
                            remindersListID🗓️: 0,
                            title: "Buy milk",
                            title🗓️: 30000000000,
                            🗓️: 60000000000
                          ),
                          [1]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 1,
                            id🗓️: 0,
                            title: "",
                            title🗓️: 0,
                            🗓️: 0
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

            @Test func `merge when the server and the client edit different fields`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "")
                        Reminder(id: 1, title: "", remindersListID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let record = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))
                record.set("Buy milk", forKey: "title", at: 30_000_000_000)
                let modificationCallback = try await syncEngine.modifyRecords(scope: .private, saving: [record])

                try await withTime(advancedBy: 60) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.isCompleted = true }.execute(db)
                    }
                }
                await modificationCallback.notify()
                try await syncEngine.process(zoneChangesIn: .private)

                await snapshot(as: .state(timestamps: true)) {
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
                            dueDate🗓️: 0,
                            id: 1,
                            id🗓️: 0,
                            isCompleted: 1,
                            isCompleted🗓️: 60000000000,
                            priority🗓️: 0,
                            remindersListID: 1,
                            remindersListID🗓️: 0,
                            title: "Buy milk",
                            title🗓️: 30000000000,
                            🗓️: 60000000000
                          ),
                          [1]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 1,
                            id🗓️: 0,
                            title: "",
                            title🗓️: 0,
                            🗓️: 0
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

            @Test func `merge when the server record was edited after the client but processed before the client`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "")
                        Reminder(id: 1, title: "", remindersListID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                try await withTime(advancedBy: 30) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.title = "Get milk" }.execute(db)
                    }
                    try await withTime(advancedBy: 30) {
                        let record = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))
                        record.set("Buy milk", forKey: "title", at: now)
                        let modificationCallback = try await syncEngine.modifyRecords(scope: .private, saving: [record])

                        await modificationCallback.notify()
                        try await syncEngine.process(zoneChangesIn: .private)
                    }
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
                await snapshot(as: .state(timestamps: true)) {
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
                            dueDate🗓️: 0,
                            id: 1,
                            id🗓️: 0,
                            isCompleted: 0,
                            isCompleted🗓️: 0,
                            priority🗓️: 0,
                            remindersListID: 1,
                            remindersListID🗓️: 0,
                            title: "Buy milk",
                            title🗓️: 60000000000,
                            🗓️: 60000000000
                          ),
                          [1]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 1,
                            id🗓️: 0,
                            title: "",
                            title🗓️: 0,
                            🗓️: 0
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

            @Test func `merge when the server record was edited and processed before the client`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "")
                        Reminder(id: 1, title: "", remindersListID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let record = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))
                record.set("Buy milk", forKey: "title", at: 30_000_000_000)
                let modificationCallback = try await syncEngine.modifyRecords(scope: .private, saving: [record])

                try await withTime(advancedBy: 60) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.title = "Get milk" }.execute(db)
                    }
                }
                await modificationCallback.notify()
                try await syncEngine.process(zoneChangesIn: .private)

                await snapshot(as: .state(timestamps: true)) {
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
                            dueDate🗓️: 0,
                            id: 1,
                            id🗓️: 0,
                            isCompleted: 0,
                            isCompleted🗓️: 0,
                            priority🗓️: 0,
                            remindersListID: 1,
                            remindersListID🗓️: 0,
                            title: "Get milk",
                            title🗓️: 60000000000,
                            🗓️: 60000000000
                          ),
                          [1]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 1,
                            id🗓️: 0,
                            title: "",
                            title🗓️: 0,
                            🗓️: 0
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

            @Test func `merge when the server record was edited before the client but processed after the client`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "")
                        Reminder(id: 1, title: "", remindersListID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let record = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))
                record.set("Buy milk", forKey: "title", at: 30_000_000_000)
                let modificationCallback = try await syncEngine.modifyRecords(scope: .private, saving: [record])

                try await withTime(advancedBy: 60) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.title = "Get milk" }.execute(db)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                await modificationCallback.notify()
                try await syncEngine.process(zoneChangesIn: .private)

                await snapshot(as: .state(timestamps: true)) {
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
                            dueDate🗓️: 0,
                            id: 1,
                            id🗓️: 0,
                            isCompleted: 0,
                            isCompleted🗓️: 0,
                            priority🗓️: 0,
                            remindersListID: 1,
                            remindersListID🗓️: 0,
                            title: "Get milk",
                            title🗓️: 60000000000,
                            🗓️: 60000000000
                          ),
                          [1]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                            recordType: "remindersLists",
                            parent: nil,
                            share: nil,
                            id: 1,
                            id🗓️: 0,
                            title: "",
                            title🗓️: 0,
                            🗓️: 0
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

            @Test func `merge with nullable fields`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Reminder(id: 1, remindersListID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                try await withTime(advancedBy: 1) {
                    let reminderRecord = try await syncEngine.private.database.record(
                        for: Reminder.recordID(for: 1)
                    )
                    reminderRecord.set(
                        Date(timeIntervalSince1970: Double(30)),
                        forKey: "dueDate",
                        at: now
                    )
                    let modificationsFinished = try await syncEngine.modifyRecords(
                        scope: .private,
                        saving: [reminderRecord]
                    )

                    try await withTime(advancedBy: 1) {
                        try await userDatabase.userWrite { db in
                            try Reminder.find(1).update { $0.priority = #bind(3) }.execute(db)
                        }
                        await modificationsFinished.notify()
                        try await syncEngine.process(zoneChangesIn: .private)
                    }

                    await snapshot(as: .state(timestamps: true)) {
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
                                dueDate: 1970-01-01 00:00:30 +0000,
                                dueDate🗓️: 1000000000,
                                id: 1,
                                id🗓️: 0,
                                isCompleted: 0,
                                isCompleted🗓️: 0,
                                priority: 3,
                                priority🗓️: 2000000000,
                                remindersListID: 1,
                                remindersListID🗓️: 0,
                                title: "",
                                title🗓️: 0,
                                🗓️: 2000000000
                              ),
                              [1]: CKRecord(
                                recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__),
                                recordType: "remindersLists",
                                parent: nil,
                                share: nil,
                                id: 1,
                                id🗓️: 0,
                                title: "Personal",
                                title🗓️: 0,
                                🗓️: 0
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
                        let reminder = try #require(try Reminder.find(1).fetch.one(db))
                        #expect(
                            reminder
                                == Reminder(
                                    id: 1,
                                    dueDate: Time.Instant(secondsSinceUnixEpoch: 30),
                                    priority: 3,
                                    remindersListID: 1
                                )
                        )
                    }
                }
            }

            @Test(arguments: Arrival.allCases, Edits.all)
            func `two values of a field`(arrival: Arrival, edits: Edits) async throws {
                try await seed(Reminder(id: 1, title: "", remindersListID: 1))

                let callback = try await editOnServer(at: edits.other) { record, time in
                    record.set("Buy milk", forKey: "title", at: time)
                }
                try await withTime(advancedBy: edits.local) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.title = "Get milk" }.execute(db)
                    }
                }
                try await deliver(callback, arrival)

                try await expect(title: edits.isLocalLater ? "Get milk" : "Buy milk")
            }

            @Test(arguments: Arrival.allCases, Edits.all)
            func `a removal meets a value on the server`(arrival: Arrival, edits: Edits) async throws {
                try await seed(Reminder(id: 1, priority: 2, title: "", remindersListID: 1))

                let callback = try await editOnServer(at: edits.other) { record, time in
                    record.set(1, forKey: "priority", at: time)
                }
                try await withTime(advancedBy: edits.local) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.priority = #bind(nil) }.execute(db)
                    }
                }
                try await deliver(callback, arrival)

                try await expect(priority: edits.isLocalLater ? nil : 1)
            }

            @Test(arguments: Arrival.allCases, Edits.all)
            func `a value meets a removal on the server`(arrival: Arrival, edits: Edits) async throws {
                try await seed(Reminder(id: 1, priority: 2, title: "", remindersListID: 1))

                let callback = try await editOnServer(at: edits.other) { record, time in
                    record.remove(forKey: "priority", at: time)
                }
                try await withTime(advancedBy: edits.local) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.priority = #bind(3) }.execute(db)
                    }
                }
                try await deliver(callback, arrival)

                try await expect(priority: edits.isLocalLater ? 3 : nil)
            }

            @Test(arguments: Arrival.allCases)
            func `an edit taken back is still the later edit`(arrival: Arrival) async throws {
                try await seed(Reminder(id: 1, title: "", remindersListID: 1))

                let callback = try await editOnServer(at: 30) { record, time in
                    record.set("Buy milk", forKey: "title", at: time)
                }
                try await withTime(advancedBy: 60) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.title = "Get milk" }.execute(db)
                        try Reminder.find(1).update { $0.title = "" }.execute(db)
                    }
                }
                try await deliver(callback, arrival)

                try await expect(title: "")
            }

            @Test(arguments: Arrival.allCases, Edits.all)
            func `the same row inserted on both devices`(arrival: Arrival, edits: Edits) async throws {
                try await userDatabase.userWrite { db in
                    try db.seed { Checklist(id: 1, title: "") }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let zoneID = try await syncEngine.private.database.record(for: Checklist.recordID(for: 1))
                    .recordID.zoneID
                let record = CKRecord(
                    recordType: "reminders",
                    recordID: CKRecord.ID(recordName: "1:reminders", zoneID: zoneID)
                )
                let time = edits.other * 1_000_000_000
                record.set(1, forKey: "id", at: time)
                record.set(0, forKey: "isCompleted", at: time)
                record.set(1, forKey: "remindersListID", at: time)
                record.set("Buy milk", forKey: "title", at: time)
                let callback = try await syncEngine.modifyRecords(scope: .private, saving: [record])

                try await withTime(advancedBy: edits.local) {
                    try await userDatabase.userWrite { db in
                        try db.seed { Reminder(id: 1, title: "Get milk", remindersListID: 1) }
                    }
                }
                try await deliver(callback, arrival)

                try await expect(title: edits.isLocalLater ? "Get milk" : "Buy milk")
            }

            private func seed(_ reminder: Reminder) async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "")
                        reminder
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)
            }

            private func editOnServer(
                at seconds: Int64,
                _ edit: (CKRecord, Int64) -> Void
            ) async throws -> SQLite.Sync.Engine.Callback {
                let record = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))
                edit(record, seconds * 1_000_000_000)
                return try await syncEngine.modifyRecords(scope: .private, saving: [record])
            }

            private func deliver(_ callback: SQLite.Sync.Engine.Callback, _ arrival: Arrival) async throws {
                switch arrival {
                case .fetchThenSend:
                    await callback.notify()
                    try await sendAll()

                case .sendThenFetch:
                    try await sendAll()
                    await callback.notify()
                }
            }

            private func sendAll() async throws {
                while !syncEngine.private.state.pendingRecordZoneChanges.isEmpty {
                    try await syncEngine.process(zoneChangesIn: .private)
                }
            }

            private func expect(title: String) async throws {
                let row = try await userDatabase.read { db in try Reminder.find(1).fetch.one(db) }
                let record = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))
                #expect(row?.title == title)
                #expect(record.encryptedValues["title"] as? String == title)
            }

            private func expect(priority: Int?) async throws {
                let row = try await userDatabase.read { db in try Reminder.find(1).fetch.one(db) }
                let record = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))
                #expect(row?.priority == priority)
                #expect(record.encryptedValues["priority"] as? Int == priority)
            }
        }
    }
#endif
