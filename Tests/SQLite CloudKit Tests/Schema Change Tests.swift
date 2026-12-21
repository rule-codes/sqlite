#if CloudKit && canImport(CloudKit)
    import Byte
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
    import Synchronization
    import Testing
    import Test_Runner_Inline_Snapshot

    extension SQLite.Sync.Engine.Fixture {
        @Suite(.timeLimit(.minutes(5)))
        @MainActor
        final class `Schema changes`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `adds a column to reminders and reminders lists`() async throws {
                let personalList = Checklist(id: 1, title: "Personal")
                let businessList = Checklist(id: 2, title: "Business")
                let reminder = Reminder(id: 1, title: "Get milk", remindersListID: 1)
                try await userDatabase.userWrite { db in
                    try db.seed {
                        personalList
                        businessList
                        reminder
                    }
                }

                try await syncEngine.process(zoneChangesIn: .private)

                try await withTime(advancedBy: 60) {
                    let personalListRecord = try await syncEngine.private.database.record(
                        for: Checklist.recordID(for: 1)
                    )
                    personalListRecord.set(1, forKey: "position", at: now)

                    let businessListRecord = try await syncEngine.private.database.record(
                        for: Checklist.recordID(for: 2)
                    )
                    businessListRecord.set(2, forKey: "position", at: now)

                    let reminderRecord = try await syncEngine.private.database.record(
                        for: Reminder.recordID(for: 1)
                    )
                    reminderRecord.set(3, forKey: "position", at: now)

                    try await syncEngine.modifyRecords(
                        scope: .private,
                        saving: [personalListRecord, businessListRecord, reminderRecord]
                    )
                    .notify()

                    try await userDatabase.userWrite { db in
                        try #sql(
                            """
                            ALTER TABLE "remindersLists"
                            ADD COLUMN "position" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 0
                            """
                        )
                        .execute(db)
                        try #sql(
                            """
                            ALTER TABLE "reminders"
                            ADD COLUMN "position" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 0
                            """
                        )
                        .execute(db)
                    }

                    let relaunchedSyncEngine = try await relaunchSyncEngine(
                        tables: syncEngine.registry.removing(Reminder.self).removing(Checklist.self).adding(ReminderWithPosition.self).adding(RemindersListWithPosition.self)
                    )
                    defer { _ = relaunchedSyncEngine }

                    let remindersLists = try await userDatabase.read { db in
                        try RemindersListWithPosition.order(by: \.id).fetch.all(db)
                    }
                    let reminders = try await userDatabase.read { db in
                        try ReminderWithPosition.order(by: \.id).fetch.all(db)
                    }

                    #expect(
                        remindersLists == [
                            RemindersListWithPosition(id: 1, title: "Personal", position: 1),
                            RemindersListWithPosition(id: 2, title: "Business", position: 2),
                        ]
                    )
                    #expect(
                        reminders == [
                            ReminderWithPosition(
                                id: 1,
                                title: "Get milk",
                                position: 3,
                                remindersListID: 1
                            )
                        ]
                    )
                }
            }

            @Test func `the old schema updates a record from the new schema`() async throws {
                let remindersListRecord = CKRecord(
                    recordType: Checklist.primary.name,
                    recordID: Checklist.recordID(for: 1)
                )
                remindersListRecord.set(1, forKey: "id", at: now)
                remindersListRecord.set("Personal", forKey: "title", at: now)
                remindersListRecord.set(42, forKey: "position", at: 0)

                try await syncEngine.modifyRecords(scope: .private, saving: [remindersListRecord]).notify()

                try await userDatabase.userWrite { db in
                    try #expect(Checklist.fetch.count(db) == 1)
                    try #expect(Checklist.find(1).fetch.one(db) == Checklist(id: 1, title: "Personal"))
                    try Checklist.find(1).update { $0.title = "My Stuff" }.execute(db)
                }
                try await syncEngine.process(zoneChangesIn: .private)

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
                    │     position: 42,                                                  │
                    │     title: "My Stuff"                                              │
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
                    syncEngine.container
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
                            position: 42,
                            title: "My Stuff"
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

            @Test func `adding a column syncs old records to the new schema`() async throws {
                let remindersList = Checklist(id: 1, title: "Personal")
                try await userDatabase.userWrite { db in
                    try db.seed {
                        remindersList
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                syncEngine.stop()

                try await userDatabase.userWrite { db in
                    try #sql(
                        """
                        ALTER TABLE "remindersLists"
                        ADD COLUMN "position" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 42
                        """
                    )
                    .execute(db)
                }

                _ = try await relaunchSyncEngine(
                    tables: syncEngine.registry.removing(Reminder.self).removing(Checklist.self).adding(ReminderWithPosition.self).adding(RemindersListWithPosition.self)
                )

                try await userDatabase.read { db in
                    try #expect(
                        RemindersListWithPosition.fetch.all(db) == [
                            RemindersListWithPosition(id: 1, title: "Personal", position: 42)
                        ]
                    )
                }
            }

            @Test func `adding a nullable column syncs old records to the new schema`() async throws {
                let remindersList = Checklist(id: 1, title: "Personal")
                try await userDatabase.userWrite { db in
                    try db.seed {
                        remindersList
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                syncEngine.stop()

                try await userDatabase.userWrite { db in
                    try #sql(
                        """
                        ALTER TABLE "remindersLists"
                        ADD COLUMN "color" INTEGER DEFAULT 42
                        """
                    )
                    .execute(db)
                }

                _ = try await relaunchSyncEngine(
                    tables: syncEngine.registry.removing(Checklist.self).adding(RemindersListWithColor.self)
                )

                try await userDatabase.read { db in
                    try #expect(
                        RemindersListWithColor.fetch.all(db) == [
                            RemindersListWithColor(id: 1, title: "Personal", color: 42)
                        ]
                    )
                }
            }

            @Test func `adding a nullable column uses the default when an old device syncs a missing color`() async throws {
                syncEngine.stop()

                try await userDatabase.userWrite { db in
                    try #sql(
                        """
                        ALTER TABLE "remindersLists"
                        ADD COLUMN "color" INTEGER DEFAULT 42
                        """
                    )
                    .execute(db)
                }

                let relaunchedSyncEngine = try await relaunchSyncEngine(
                    tables: syncEngine.registry.removing(Checklist.self).adding(RemindersListWithColor.self)
                )

                try await withTime(advancedBy: 1) {
                    let remindersListRecord = CKRecord(
                        recordType: Checklist.primary.name,
                        recordID: Checklist.recordID(for: 1)
                    )
                    remindersListRecord.set(1, forKey: "id", at: now)
                    remindersListRecord.set("My stuff", forKey: "title", at: now)
                    try await relaunchedSyncEngine
                        .modifyRecords(scope: .private, saving: [remindersListRecord])
                        .notify()

                    try await userDatabase.read { db in
                        try #expect(
                            RemindersListWithColor.fetch.all(db) == [
                                RemindersListWithColor(id: 1, title: "My stuff", color: 42)
                            ]
                        )
                    }
                    await snapshot(as: .state) {
                        relaunchedSyncEngine.container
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
            }

            @Test func `adding a nullable column keeps null when a new device syncs a null color`() async throws {
                syncEngine.stop()

                try await userDatabase.userWrite { db in
                    try #sql(
                        """
                        ALTER TABLE "remindersLists"
                        ADD COLUMN "color" INTEGER DEFAULT 42
                        """
                    )
                    .execute(db)
                }

                let relaunchedSyncEngine = try await relaunchSyncEngine(
                    tables: syncEngine.registry.removing(Checklist.self).adding(RemindersListWithColor.self)
                )

                try await withTime(advancedBy: 1) {
                    let remindersListRecord = CKRecord(
                        recordType: Checklist.primary.name,
                        recordID: Checklist.recordID(for: 1)
                    )
                    remindersListRecord.set(1, forKey: "id", at: now)
                    remindersListRecord.set("My stuff", forKey: "title", at: now)
                    remindersListRecord.remove(forKey: "color", at: now)
                    try await relaunchedSyncEngine
                        .modifyRecords(scope: .private, saving: [remindersListRecord])
                        .notify()

                    try await userDatabase.read { db in
                        try #expect(
                            RemindersListWithColor.fetch.all(db) == [
                                RemindersListWithColor(id: 1, title: "My stuff", color: nil)
                            ]
                        )
                    }
                    await snapshot(as: .state) {
                        relaunchedSyncEngine.container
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
            }

            @Test func `the new schema updates a record from the old schema`() async throws {
                let remindersList = Checklist(id: 1, title: "Personal")
                try await userDatabase.userWrite { db in
                    try db.seed { remindersList }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let remindersListRecord = try await syncEngine.private.database.record(
                    for: Checklist.recordID(for: 1)
                )
                remindersListRecord.set("My Stuff", forKey: "title", at: 1_000_000_000)
                remindersListRecord.set(42, forKey: "position", at: 1_000_000_000)
                try await syncEngine.modifyRecords(scope: .private, saving: [remindersListRecord]).notify()

                try await userDatabase.read { db in
                    try #expect(Checklist.find(1).fetch.one(db) == Checklist(id: 1, title: "My Stuff"))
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
                    │     position: 42,                                                  │
                    │     title: "My Stuff"                                              │
                    │   ),                                                               │
                    │   share: nil,                                                      │
                    │   _isDeleted: false,                                               │
                    │   _hasLastKnownServerRecord: true,                                 │
                    │   _isShared: false,                                                │
                    │   userModificationTime: 1000000000                                 │
                    │ )                                                                  │
                    └────────────────────────────────────────────────────────────────────┘
                    """
                }
                await snapshot(as: .state) {
                    syncEngine.container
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
                            position: 42,
                            title: "My Stuff"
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

            @Test func `running with the new schema when the old schema saves a record and the new schema updates it`() async throws {
                syncEngine.stop()
                try await syncEngine.uninstall()

                try await userDatabase.userWrite { db in
                    try #sql(
                        """
                        ALTER TABLE "remindersLists"
                        ADD COLUMN "position" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 0
                        """
                    )
                    .execute(db)
                }
                let newSyncEngine = try await relaunchSyncEngine(
                    tables: syncEngine.registry.removing(Checklist.self).adding(RemindersListWithPosition.self)
                )
                defer { _ = newSyncEngine }

                let remindersListRecord = CKRecord(
                    recordType: Checklist.primary.name,
                    recordID: Checklist.recordID(for: 1)
                )
                remindersListRecord.set(1, forKey: "id", at: now)
                remindersListRecord.set("Personal", forKey: "title", at: now)

                try await newSyncEngine.modifyRecords(scope: .private, saving: [remindersListRecord])
                    .notify()

                try await userDatabase.read { db in
                    try #expect(
                        RemindersListWithPosition.find(1).fetch.one(db)
                            == RemindersListWithPosition(id: 1, title: "Personal", position: 0)
                    )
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

                try await userDatabase.userWrite { db in
                    try RemindersListWithPosition.find(1).update {
                        $0.title = "My Stuff"
                        $0.position = 42
                    }
                    .execute(db)
                }
                try await newSyncEngine.process(zoneChangesIn: .private)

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
                    │     position: 42,                                                  │
                    │     title: "My Stuff"                                              │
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
                    syncEngine.container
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
                            position: 42,
                            title: "My Stuff"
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

            @Test func `adds an asset column to reminders lists`() async throws {
                let personalList = Checklist(id: 1, title: "Personal")
                try await userDatabase.userWrite { db in
                    try db.seed {
                        personalList
                    }
                }

                try await syncEngine.process(zoneChangesIn: .private)

                try await withTime(advancedBy: 60) {
                    let personalListRecord = try await syncEngine.private.database.record(
                        for: Checklist.recordID(for: 1)
                    )
                    try personalListRecord.set(
                        bytes: [Byte](utf8: "image"),
                        forKey: "image",
                        at: now,
                        files: memory
                    )

                    try await syncEngine.modifyRecords(
                        scope: .private,
                        saving: [personalListRecord]
                    )
                    .notify()

                    try await userDatabase.userWrite { db in
                        try #sql(
                            """
                            ALTER TABLE "remindersLists"
                            ADD COLUMN "image" BLOB NOT NULL ON CONFLICT REPLACE DEFAULT X''
                            """
                        )
                        .execute(db)
                    }

                    let relaunchedSyncEngine = try await relaunchSyncEngine(
                        tables: syncEngine.registry.removing(Checklist.self).adding(RemindersListWithData.self)
                    )
                    defer { _ = relaunchedSyncEngine }

                    let remindersLists = try await userDatabase.read { db in
                        try RemindersListWithData.order(by: \.id).fetch.all(db)
                    }

                    #expect(
                        remindersLists == [
                            RemindersListWithData(id: 1, image: [Byte](utf8: "image"), title: "Personal")
                        ]
                    )
                }
            }

            @Test func `adds an asset column to reminders lists and redownloads the assets`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Checklist(id: 2, title: "Business")
                        Checklist(id: 3, title: "Secret")
                    }
                }

                try await syncEngine.process(zoneChangesIn: .private)

                try await withTime(advancedBy: 60) {
                    let personalListRecord = try await syncEngine.private.database.record(
                        for: Checklist.recordID(for: 1)
                    )
                    try personalListRecord.set(
                        bytes: [Byte](utf8: "personal-image"),
                        forKey: "image",
                        at: now,
                        files: memory
                    )
                    let businessListRecord = try await syncEngine.private.database.record(
                        for: Checklist.recordID(for: 2)
                    )
                    try businessListRecord.set(
                        bytes: [Byte](utf8: "business-image"),
                        forKey: "image",
                        at: now,
                        files: memory
                    )
                    let secretListRecord = try await syncEngine.private.database.record(
                        for: Checklist.recordID(for: 3)
                    )
                    try secretListRecord.set(
                        bytes: [Byte](utf8: "secret-image"),
                        forKey: "image",
                        at: now,
                        files: memory
                    )

                    try await syncEngine.modifyRecords(
                        scope: .private,
                        saving: [personalListRecord, businessListRecord, secretListRecord]
                    )
                    .notify()

                    memory.storage.withLock { $0.removeAll() }

                    try await userDatabase.userWrite { db in
                        try #sql(
                            """
                            ALTER TABLE "remindersLists"
                            ADD COLUMN "image" BLOB NOT NULL ON CONFLICT REPLACE DEFAULT X''
                            """
                        )
                        .execute(db)
                    }

                    let relaunchedSyncEngine = try await relaunchSyncEngine(
                        tables: syncEngine.registry.removing(Checklist.self).adding(RemindersListWithData.self)
                    )
                    defer { _ = relaunchedSyncEngine }

                    let remindersLists = try await userDatabase.read { db in
                        try RemindersListWithData.order(by: \.id).fetch.all(db)
                    }

                    #expect(
                        remindersLists == [
                            RemindersListWithData(id: 1, image: [Byte](utf8: "personal-image"), title: "Personal"),
                            RemindersListWithData(id: 2, image: [Byte](utf8: "business-image"), title: "Business"),
                            RemindersListWithData(id: 3, image: [Byte](utf8: "secret-image"), title: "Secret"),
                        ]
                    )
                }
            }

            @Test func `syncs a new table`() async throws {
                try await withTime(advancedBy: 60) {
                    let imageRecord = CKRecord(
                        recordType: "images",
                        recordID: Image.recordID(for: 1)
                    )
                    imageRecord.set(1, forKey: "id", at: now)
                    imageRecord.set("A good image", forKey: "caption", at: now)
                    imageRecord.set(Data("image".utf8), forKey: "image", at: now)

                    try await syncEngine.modifyRecords(
                        scope: .private,
                        saving: [imageRecord]
                    )
                    .notify()
                    syncEngine.stop()

                    memory.storage.withLock { $0.removeAll() }

                    try await userDatabase.userWrite { db in
                        try #sql(
                            """
                            CREATE TABLE "images" (
                              "id" INTEGER PRIMARY KEY AUTOINCREMENT,
                              "caption" TEXT NOT NULL,
                              "image" BLOB NOT NULL
                            )
                            """
                        )
                        .execute(db)
                    }

                    let relaunchedSyncEngine = try await relaunchSyncEngine(
                        tables: syncEngine.registry.adding(Image.self)
                    )
                    defer { _ = relaunchedSyncEngine }

                    try await userDatabase.read { db in
                        try #expect(
                            Image.order(by: \.id).fetch.all(db) == [
                                Image(id: 1, image: [Byte](utf8: "image"), caption: "A good image")
                            ]
                        )
                    }

                    await snapshot(as: .state) {
                        relaunchedSyncEngine.container
                    } matches: {
                        """
                        Container(
                          privateCloudDatabase: Database(
                            databaseScope: .private,
                            storage: [
                              [0]: CKRecord(
                                recordID: CKRecord.ID(1:images/zone/__defaultOwner__),
                                recordType: "images",
                                parent: nil,
                                share: nil,
                                caption: "A good image",
                                id: 1,
                                image: Data(5 bytes)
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

            @Test(.timeLimit(.minutes(1))) func `a new table whose setup stopped halfway is registered and queued once`() async throws {
                let imageRecord = CKRecord(recordType: "images", recordID: Image.recordID(for: 1))
                imageRecord.set(1, forKey: "id", at: now)
                imageRecord.set("From iCloud", forKey: "caption", at: now)
                try imageRecord.set(bytes: [Byte](utf8: "image"), forKey: "image", at: now, files: memory)
                try await syncEngine.modifyRecords(scope: .private, saving: [imageRecord]).notify()
                syncEngine.stop()
                memory.storage.withLock { $0.removeAll() }
                await container.privateCloudDatabase.access { $0.unreachable = true }

                try await userDatabase.userWrite { db in
                    try #sql(
                        """
                        CREATE TABLE "images" (
                          "id" INTEGER PRIMARY KEY AUTOINCREMENT,
                          "caption" TEXT NOT NULL,
                          "image" BLOB NOT NULL
                        )
                        """
                    )
                    .execute(db)
                    try #sql(#"INSERT INTO "images" ("id", "caption", "image") VALUES (2, 'Local', X'')"#).execute(db)
                }

                let relaunchedSyncEngine = try await relaunchSyncEngine(
                    tables: syncEngine.registry.adding(Image.self)
                )
                func changes() async throws(SQLite.Sync.Engine.Error) -> [SQLite.Sync.Change] {
                    try await relaunchedSyncEngine.metadatabase.read { db in
                        try SQLite.Sync.Change.order(by: \.recordName).fetch.all(db)
                    }
                }
                let registered = try await relaunchedSyncEngine.metadatabase.read { db in
                    try RecordType.where { $0.tableName.eq("images") }.fetch.count(db)
                }
                #expect(registered == 1)
                #expect(try await changes().isEmpty)

                await container.privateCloudDatabase.access { $0.unreachable = false }
                relaunchedSyncEngine.stop()
                try await relaunchedSyncEngine.start()
                try await userDatabase.read { db in
                    try #expect(
                        Image.order(by: \.id).fetch.all(db) == [
                            Image(id: 1, image: [Byte](utf8: "image"), caption: "From iCloud"),
                            Image(id: 2, image: [], caption: "Local"),
                        ]
                    )
                }
                let queued = try await changes()
                #expect(queued.map(\.recordName) == ["2:images"])
                #expect(queued.map(\.revision) == [2])

                relaunchedSyncEngine.stop()
                try await relaunchedSyncEngine.start()
                #expect(try await changes() == queued)
            }

            @Test(.timeLimit(.minutes(1))) func `a new table keeps a local edit that iCloud has not confirmed`() async throws {
                let imageRecord = CKRecord(recordType: "images", recordID: Image.recordID(for: 1))
                imageRecord.set(1, forKey: "id", at: now)
                imageRecord.set("From iCloud", forKey: "caption", at: now)
                imageRecord.set(Data("image".utf8), forKey: "image", at: now)
                try await syncEngine.modifyRecords(scope: .private, saving: [imageRecord]).notify()
                syncEngine.stop()

                try await userDatabase.userWrite { db in
                    try #sql(
                        """
                        CREATE TABLE "images" (
                          "id" INTEGER PRIMARY KEY AUTOINCREMENT,
                          "caption" TEXT NOT NULL,
                          "image" BLOB NOT NULL
                        )
                        """
                    )
                    .execute(db)
                    try #sql(#"INSERT INTO "images" ("id", "caption", "image") VALUES (1, 'Edited here', X'')"#).execute(db)
                }
                let relaunchedSyncEngine = try await SQLite.Sync.Engine(
                    container: container,
                    userDatabase: userDatabase,
                    tables: syncEngine.registry.adding(Image.self),
                    startImmediately: false,
                    files: memory,
                    now: { [time] in time() },
                    uuid: { [uuid] in uuid() },
                    clock: testClock
                )
                try await withTime(advancedBy: 60) {
                    try await userDatabase.userWrite { db in
                        try #sql(#"UPDATE "images" SET "caption" = 'Edited here again' WHERE "id" = 1"#).execute(db)
                    }
                }
                try await relaunchedSyncEngine.start()

                try await userDatabase.read { db in
                    try #expect(Image.find(1).select(\.caption).fetch.one(db) == "Edited here again")
                }
                let queued = try await relaunchedSyncEngine.metadatabase.read { db in
                    try SQLite.Sync.Change.select(\.recordName).fetch.all(db)
                }
                #expect(queued == ["1:images"])
            }

            @Test func `ignores an outside record`() async throws {
                let customRecord = CKRecord(
                    recordType: "customRecord",
                    recordID: CKRecord.ID(
                        recordName: "customRecord",
                        zoneID: SQLite.Sync.Engine.defaultTestZone.zoneID
                    )
                )
                try await syncEngine.modifyRecords(scope: .private, saving: [customRecord]).notify()
                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.all
                } matches: {
                    """
                    (No results)
                    """
                }
            }

            @Test func `ignores an outside record with a colon`() async throws {
                let customRecord = CKRecord(
                    recordType: "customRecord",
                    recordID: CKRecord.ID(
                        recordName: "1:customRecord",
                        zoneID: SQLite.Sync.Engine.defaultTestZone.zoneID
                    )
                )
                try await syncEngine.modifyRecords(scope: .private, saving: [customRecord]).notify()
                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.all
                } matches: {
                    """
                    (No results)
                    """
                }
            }

            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
            private func relaunchSyncEngine(tables: SQLite.Sync.Registry) async throws -> SQLite.Sync.Engine {
                try await SQLite.Sync.Engine(
                    container: container,
                    userDatabase: userDatabase,
                    tables: tables,
                    files: memory,
                    now: { [time] in time() },
                    uuid: { [uuid] in uuid() },
                    clock: testClock
                )
            }
        }
    }

    @Table("remindersLists")
    private struct RemindersListWithPosition: Equatable, Identifiable {
        let id: Int
        var title = ""
        var position = 0
    }

    @Table("remindersLists")
    private struct RemindersListWithColor: Equatable, Identifiable {
        let id: Int
        var title = ""
        var color: Int?
    }

    @Table("reminders")
    private struct ReminderWithPosition: Equatable, Identifiable {
        let id: Int
        var title = ""
        var position = 0
        var remindersListID: Checklist.ID
    }

    @Table("remindersLists")
    private struct RemindersListWithData: Equatable, Identifiable {
        let id: Int
        var image: [Byte]
        var title = ""
    }

    @Table("images")
    private struct Image: Equatable, Identifiable {
        let id: Int
        var image: [Byte]
        var caption = ""
    }
#endif
