#if SQL && CloudKit && canImport(CloudKit)
    import Cardinal
    import CloudKit
    import ISO_9075_3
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
        final class `Sharing permissions`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `inserting a record into a read-only shared reminders list is rejected`() async throws {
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
                share.publicPermission = .readOnly
                share.currentUserParticipant?.permission = .readOnly

                try await syncEngine
                    .accept(
                        ShareMetadata(
                            containerIdentifier: container.containerIdentifier!,
                            hierarchicalRootRecordID: remindersListRecord.recordID,
                            rootRecord: remindersListRecord,
                            share: share
                        )
                    )

                try await self.userDatabase.userWrite { db in
                    var error: ISO.`9075`.`3`.Error?
                    do {
                        try db.seed {
                            Reminder(id: 1, title: "Get milk", remindersListID: 1)
                        }
                    } catch let thrown {
                        error = thrown as? ISO.`9075`.`3`.Error
                    }
                    #expect(error != nil)
                    #expect(error.map { SQLite.Error($0) }?.message == SQLite.Sync.Engine.Abort.permission)
                    try #expect(Reminder.all.fetch.count(db) == 0)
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
            }

            @Test func `deleting a reminder in a read-only shared reminders list is rejected`() async throws {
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
                let reminderRecord = CKRecord(
                    recordType: Reminder.primary.name,
                    recordID: Reminder.recordID(for: 1, zoneID: externalZone.zoneID)
                )
                reminderRecord.set(1, forKey: "id", at: now)
                reminderRecord.set("Get milk", forKey: "title", at: now)
                reminderRecord.set(1, forKey: "remindersListID", at: now)
                reminderRecord.parent = CKRecord.Reference(record: remindersListRecord, action: .none)
                let share = CKShare(
                    rootRecord: remindersListRecord,
                    shareID: CKRecord.ID(
                        recordName: "share-\(remindersListRecord.recordID.recordName)",
                        zoneID: remindersListRecord.recordID.zoneID
                    )
                )
                share.publicPermission = .readOnly
                share.currentUserParticipant?.permission = .readOnly

                _ = try await syncEngine.modifyRecords(
                    scope: .shared,
                    saving: [reminderRecord, remindersListRecord, share]
                )

                let freshRemindersListRecord = try await syncEngine.shared.database.record(
                    for: remindersListRecord.recordID
                )
                let freshShare = try #require(
                    await syncEngine.shared.database.record(for: share.recordID) as? CKShare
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

                try await self.userDatabase.userWrite { db in
                    var error: ISO.`9075`.`3`.Error?
                    do {
                        try Reminder.find(1).delete().execute(db)
                    } catch let thrown {
                        error = thrown as? ISO.`9075`.`3`.Error
                    }
                    #expect(error != nil)
                    #expect(error.map { SQLite.Error($0) }?.message == SQLite.Sync.Engine.Abort.permission)
                    try #expect(Reminder.count().fetch.one(db) == 1)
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

            @Test func `editing a reminder in a read-only shared reminders list is rejected`() async throws {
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
                let reminderRecord = CKRecord(
                    recordType: Reminder.primary.name,
                    recordID: Reminder.recordID(for: 1, zoneID: externalZone.zoneID)
                )
                reminderRecord.set(1, forKey: "id", at: now)
                reminderRecord.set("Get milk", forKey: "title", at: now)
                reminderRecord.set(1, forKey: "remindersListID", at: now)
                reminderRecord.set(false, forKey: "isCompleted", at: now)
                reminderRecord.parent = CKRecord.Reference(record: remindersListRecord, action: .none)
                let share = CKShare(
                    rootRecord: remindersListRecord,
                    shareID: CKRecord.ID(
                        recordName: "share-\(remindersListRecord.recordID.recordName)",
                        zoneID: remindersListRecord.recordID.zoneID
                    )
                )
                share.publicPermission = .readOnly
                share.currentUserParticipant?.permission = .readOnly
                _ = try await syncEngine.modifyRecords(
                    scope: .shared,
                    saving: [remindersListRecord, reminderRecord, share]
                )

                let freshRemindersListRecord = try await syncEngine.shared.database.record(
                    for: remindersListRecord.recordID
                )
                let freshShare = try #require(
                    await syncEngine.shared.database.record(for: share.recordID) as? CKShare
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

                try await self.userDatabase.userWrite { db in
                    var error: ISO.`9075`.`3`.Error?
                    do {
                        try Reminder.update { $0.isCompleted = true }.execute(db)
                    } catch let thrown {
                        error = thrown as? ISO.`9075`.`3`.Error
                    }
                    #expect(error != nil)
                    #expect(error.map { SQLite.Error($0) }?.message == SQLite.Sync.Engine.Abort.permission)
                    try #expect(Reminder.where(\.isCompleted).fetch.count(db) == 0)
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

            @Test func `creating a record when local has permission but CloudKit does not`() async throws {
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
                share.publicPermission = .readWrite
                share.currentUserParticipant?.permission = .readWrite

                try await syncEngine
                    .accept(
                        ShareMetadata(
                            containerIdentifier: container.containerIdentifier!,
                            hierarchicalRootRecordID: remindersListRecord.recordID,
                            rootRecord: remindersListRecord,
                            share: share
                        )
                    )

                let freshShare = try #require(try await syncEngine.shared.database.record(for: share.recordID) as? CKShare)
                freshShare.publicPermission = .readOnly
                freshShare.currentUserParticipant?.permission = .readOnly
                _ = try await syncEngine.modifyRecords(scope: .shared, saving: [freshShare])
                try await withTime(advancedBy: 1) {
                    try await self.userDatabase.userWrite { db in
                        try db.seed {
                            Reminder(id: 1, title: "Get milk", remindersListID: 1)
                        }
                    }
                }
                try await syncEngine.process(zoneChangesIn: .shared)

                try await self.userDatabase.read { db in
                    try #expect(Reminder.all.fetch.count(db) == 0)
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
            }

            @Test func `editing a record when local has permission but CloudKit does not`() async throws {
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
                share.publicPermission = .readWrite
                share.currentUserParticipant?.permission = .readWrite

                try await syncEngine
                    .accept(
                        ShareMetadata(
                            containerIdentifier: container.containerIdentifier!,
                            hierarchicalRootRecordID: remindersListRecord.recordID,
                            rootRecord: remindersListRecord,
                            share: share
                        )
                    )

                let freshShare = try #require(try await syncEngine.shared.database.record(for: share.recordID) as? CKShare)
                freshShare.publicPermission = .readOnly
                freshShare.currentUserParticipant?.permission = .readOnly
                _ = try await syncEngine.modifyRecords(scope: .shared, saving: [freshShare])

                try await withTime(advancedBy: 1) {
                    try await self.userDatabase.userWrite { db in
                        try Checklist.find(1).update { $0.title = "Business" }.execute(db)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .shared)

                try await self.userDatabase.read { db in
                    try #expect(Checklist.find(1).fetch.one(db) == Checklist(id: 1, title: "Personal"))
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
            }
        }
    }
#endif
