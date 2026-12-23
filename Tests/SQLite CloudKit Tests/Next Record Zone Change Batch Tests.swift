#if CloudKit && canImport(CloudKit)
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
    import Time

    extension SQLite.Sync.Engine.Fixture {
        @Suite(.timeLimit(.minutes(5)))
        @MainActor
        final class `Next record zone change batch`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `sends nothing for a record without metadata`() async throws {
                syncEngine.private.state.add(
                    pendingRecordZoneChanges: [.saveRecord(Reminder.recordID(for: 1))]
                )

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

            @Test func `sends nothing for a non-existent table`() async throws {
                try await userDatabase.userWrite { db in
                    try SQLite.Sync.Metadata.insert {
                        SQLite.Sync.Metadata(
                            recordPrimaryKey: "1",
                            recordType: UnrecognizedTable.primary.name,
                            zoneName: "zone-name",
                            ownerName: "owner-name",
                            userModificationTime: Time.Instant(secondsSinceUnixEpoch: 0)
                        )
                    }
                    .execute(db)
                }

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
                        storage: []
                      )
                    )
                    """
                }
                #expect(try await takeUnconfirmedChanges() == ["1:unrecognizedTables"])
            }

            @Test func `CloudKit sending a non-existent table`() async throws {
                let record = CKRecord(
                    recordType: UnrecognizedTable.primary.name,
                    recordID: UnrecognizedTable.recordID(for: 1)
                )
                record.set(1, forKey: "id", at: now)
                try await syncEngine.modifyRecords(scope: .private, saving: [record]).notify()

                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.select(\.recordName)
                } matches: {
                    """
                    ┌────────────────────────┐
                    │ "1:unrecognizedTables" │
                    └────────────────────────┘
                    """
                }

                try await syncEngine.modifyRecords(scope: .private, deleting: [record.recordID]).notify()

                await snapshot(as: .rows(in: syncEngine.metadatabase.database, drawing: State.draw)) {
                    SQLite.Sync.Metadata.select(\.recordName)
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

            @Test func `sends nothing for a metadata row with no corresponding record row`() async throws {
                try await userDatabase.userWrite { db in
                    try SQLite.Sync.Metadata.insert {
                        SQLite.Sync.Metadata(
                            recordPrimaryKey: "1",
                            recordType: Checklist.primary.name,
                            zoneName: syncEngine.defaultZone.zoneID.zoneName,
                            ownerName: syncEngine.defaultZone.zoneID.ownerName,
                            userModificationTime: Time.Instant(secondsSinceUnixEpoch: 0)
                        )
                    }
                    .execute(db)
                }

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

            @Test func `saves a record`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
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

            @Test(.timeLimit(.minutes(1))) func `a cancelled batch leaves its records queued`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                    }
                }
                let id = Checklist.recordID(for: 1)
                let syncEngine = self.syncEngine
                let batch = await Task {
                    unsafe withUnsafeCurrentTask { unsafe $0?.cancel() }
                    return await syncEngine.nextRecordZoneChangeBatch(syncEngine: syncEngine.private)
                }
                .value
                #expect(batch?.recordsToSave.isEmpty ?? true)
                try #require(syncEngine.private.state.pendingRecordZoneChanges.contains(.saveRecord(id)))

                try await syncEngine.process(zoneChangesIn: .private)
                let record = try await syncEngine.private.database.record(for: id)
                #expect(record.encryptedValues["title"] == "Personal")
            }

            @Test func `orders a batch strictly when it holds tables the sort does not know`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                    }
                }
                let zoneID = syncEngine.defaultZone.zoneID
                let deletions = [
                    CKRecord.ID(recordName: "no-table", zoneID: zoneID),
                    CKRecord.ID(recordName: "1:zzz", zoneID: zoneID),
                    Checklist.recordID(for: 2),
                    UnrecognizedTable.recordID(for: 2),
                    Reminder.recordID(for: 2),
                ]
                syncEngine.private.state.add(
                    pendingRecordZoneChanges: [.saveRecord(UnrecognizedTable.recordID(for: 1))]
                        + deletions.map { .deleteRecord($0) }
                )

                let batch = try #require(
                    await syncEngine.nextRecordZoneChangeBatch(syncEngine: syncEngine.private)
                )
                #expect(
                    batch.recordsToSave.map(\.recordID) == [
                        Checklist.recordID(for: 1),
                        Reminder.recordID(for: 1),
                    ]
                )
                #expect(
                    batch.recordIDsToDelete == [
                        Reminder.recordID(for: 2),
                        Checklist.recordID(for: 2),
                        UnrecognizedTable.recordID(for: 2),
                        CKRecord.ID(recordName: "1:zzz", zoneID: zoneID),
                        CKRecord.ID(recordName: "no-table", zoneID: zoneID),
                    ]
                )

                syncEngine.private.state.remove(pendingRecordZoneChanges: deletions.map { .deleteRecord($0) })
                syncEngine.private.state.add(
                    pendingRecordZoneChanges: batch.recordsToSave.map { .saveRecord($0.recordID) }
                )
                try await syncEngine.process(zoneChangesIn: .private)
            }

            @Test func `saves a record with a parent`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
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

            @Test func `saves a private record`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Pin(remindersListID: 1, position: 42)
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
                            recordID: CKRecord.ID(1:remindersListPrivates/zone/__defaultOwner__),
                            recordType: "remindersListPrivates",
                            parent: nil,
                            share: nil,
                            position: 42,
                            remindersListID: 1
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

            @Test func `editing between the batch and the sent record zone changes`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                try await withTime(advancedBy: 1) {
                    try await userDatabase.userWrite { db in
                        try Checklist.find(1).update { $0.title = "Personal 2" }.execute(db)
                    }

                    let changes = try await syncEngine.send(zoneChangesIn: .private)

                    try await withTime(advancedBy: 1) {
                        try await userDatabase.userWrite { db in
                            try Checklist.find(1).update { $0.title = "Personal 3" }.execute(db)
                        }
                        await changes.receive()
                        try await syncEngine.process(zoneChangesIn: .private)

                        try await userDatabase.read { db in
                            try #expect(Checklist.fetch.all(db) == [Checklist(id: 1, title: "Personal 3")])
                        }
                        await snapshot(as: .state(timestamps: true, recordChangeTags: true)) {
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
                                    recordChangeTag: 3,
                                    id: 1,
                                    id🗓️: 0,
                                    title: "Personal 3",
                                    title🗓️: 2000000000,
                                    🗓️: 2000000000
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
    }

    @Table("unrecognizedTables")
    private struct UnrecognizedTable {
        let id: Int
    }
#endif
