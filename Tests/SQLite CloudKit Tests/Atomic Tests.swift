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
        final class `Atomic zone changes`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `an edit conflict and a new record`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let remindersListRecord = try await syncEngine.private.database.record(
                    for: Checklist.recordID(for: 1)
                )
                remindersListRecord.set("My stuff", forKey: "title", at: 1_000_000_000)
                let (saveResults, _) = try await syncEngine.private.database.modifyRecords(saving: [
                    remindersListRecord
                ])
                #expect(saveResults.values.allSatisfy { $0.error == nil })

                try await withTime(advancedBy: 2) {
                    try await userDatabase.userWrite { db in
                        try Checklist.find(1).update { $0.title = "Stuff" }.execute(db)
                        try Checklist.insert { Checklist(id: 2, title: "Business") }.execute(db)
                    }
                }
                try await syncEngine.process(
                    zoneChangesIn: .private,
                    forceAtomicByZone: true
                )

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

                try await syncEngine.process(
                    zoneChangesIn: .private,
                    forceAtomicByZone: true
                )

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
                            title: "Stuff"
                          ),
                          [1]: CKRecord(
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

            @Test func `an edit conflict and a deleted record`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Checklist(id: 2, title: "Business")
                    }
                }
                try await syncEngine.process(
                    zoneChangesIn: .private,
                    forceAtomicByZone: true
                )

                let remindersListRecord = try await syncEngine.private.database.record(
                    for: Checklist.recordID(for: 1)
                )
                remindersListRecord.set("My stuff", forKey: "title", at: 1_000_000_000)
                let (saveResults, _) = try await syncEngine.private.database.modifyRecords(saving: [
                    remindersListRecord
                ])
                #expect(saveResults.values.allSatisfy { $0.error == nil })

                try await withTime(advancedBy: 2) {
                    try await userDatabase.userWrite { db in
                        try Checklist.find(1).update { $0.title = "Stuff" }.execute(db)
                        try Checklist.find(2).delete().execute(db)
                    }
                }
                try await syncEngine.process(
                    zoneChangesIn: .private,
                    forceAtomicByZone: true
                )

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
                          ),
                          [1]: CKRecord(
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

                try await syncEngine.process(
                    zoneChangesIn: .private,
                    forceAtomicByZone: true
                )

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
                            title: "Stuff"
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
