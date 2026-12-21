#if CloudKit && canImport(CloudKit)
    import CloudKit
    import Foundation
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import SQL_Foundation_Integration
    import SQLite_Test_Support
    import Testing

    extension SQLite.Sync.Engine.Fixture {
        @MainActor
        final class `Reinserts`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test(.timeLimit(.minutes(1)))
            func `a row deleted and inserted again in one transaction is saved`() async throws {
                try await seed()
                try await userDatabase.userWrite { db in
                    try Reminder.find(1).delete().execute(db)
                    try Reminder.insert { Reminder(id: 1, title: "Again", remindersListID: 1) }.execute(db)
                }

                #expect(syncEngine.private.state.pendingRecordZoneChanges == [.saveRecord(Reminder.recordID(for: 1))])
                try await syncEngine.process(zoneChangesIn: .private)
                try await expect(title: "Again", parent: 1)
            }

            @Test(.timeLimit(.minutes(1)))
            func `a row deleted and inserted again in a later transaction is saved`() async throws {
                try await seed()
                try await userDatabase.userWrite { db in
                    try Reminder.find(1).delete().execute(db)
                }
                try await userDatabase.userWrite { db in
                    try Reminder.insert { Reminder(id: 1, title: "Again", remindersListID: 1) }.execute(db)
                }

                #expect(syncEngine.private.state.pendingRecordZoneChanges == [.saveRecord(Reminder.recordID(for: 1))])
                try await syncEngine.process(zoneChangesIn: .private)
                try await expect(title: "Again", parent: 1)
            }

            @Test(.timeLimit(.minutes(1)))
            func `a row inserted again under a new parent is saved under it`() async throws {
                try await seed()
                try await userDatabase.userWrite { db in
                    try db.seed { Checklist(id: 2, title: "Work") }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                try await userDatabase.userWrite { db in
                    try Reminder.find(1).delete().execute(db)
                }
                try await userDatabase.userWrite { db in
                    try Reminder.insert { Reminder(id: 1, title: "Again", remindersListID: 2) }.execute(db)
                }

                try await syncEngine.process(zoneChangesIn: .private)
                try await expect(title: "Again", parent: 2)
            }

            @Test(.timeLimit(.minutes(1)))
            func `a reinsert that is rolled back leaves the delete`() async throws {
                try await seed()
                try await userDatabase.userWrite { db in
                    try Reminder.find(1).delete().execute(db)
                }
                try await userDatabase.database.withRollback { db in
                    try Reminder.insert { Reminder(id: 1, title: "Again", remindersListID: 1) }.execute(db)
                }

                #expect(syncEngine.private.state.pendingRecordZoneChanges == [.deleteRecord(Reminder.recordID(for: 1))])
                try await syncEngine.process(zoneChangesIn: .private)
                #expect(await stored(Reminder.recordID(for: 1)) == nil)
                try await userDatabase.read { db in
                    let reminder = try Reminder.find(1).fetch.one(db)
                    #expect(reminder == nil)
                }
            }

            @Test(.timeLimit(.minutes(1)))
            func `a row inserted again after its delete was sent and before it was confirmed is saved`() async throws {
                try await seed()
                try await userDatabase.userWrite { db in
                    try Reminder.find(1).delete().execute(db)
                }
                let sent = try await syncEngine.send(zoneChangesIn: .private)
                try await userDatabase.userWrite { db in
                    try Reminder.insert { Reminder(id: 1, title: "Again", remindersListID: 1) }.execute(db)
                }
                await sent.receive()

                try await syncEngine.process(zoneChangesIn: .private)
                try await expect(title: "Again", parent: 1)
            }

            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
            private func seed() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Groceries")
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)
            }

            private func stored(_ id: CKRecord.ID) async -> CKRecord? {
                await syncEngine.private.database.access { $0.storage[id.zoneID]?.records[id]?.copy() as? CKRecord }
            }

            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
            private func expect(title: String, parent: Int, sourceLocation: SourceLocation = #_sourceLocation) async throws {
                #expect(syncEngine.private.state.pendingRecordZoneChanges.isEmpty, sourceLocation: sourceLocation)
                let record = await stored(Reminder.recordID(for: 1))
                #expect(record?.encryptedValues["title"] as? String == title, sourceLocation: sourceLocation)
                #expect(record?.parent?.recordID == Checklist.recordID(for: parent), sourceLocation: sourceLocation)
                try await userDatabase.read { db in
                    let reminder = try Reminder.find(1).fetch.one(db)
                    #expect(reminder?.title == title, sourceLocation: sourceLocation)
                    #expect(reminder?.remindersListID == parent, sourceLocation: sourceLocation)
                }
                try await syncEngine.metadatabase.read { db in
                    let metadata = try SQLite.Sync.Metadata.find(Reminder.recordID(for: 1)).fetch.one(db)
                    #expect(metadata?._isDeleted == false, sourceLocation: sourceLocation)
                }
                #expect(try await takeUnconfirmedChanges().isEmpty, sourceLocation: sourceLocation)
            }
        }
    }
#endif
