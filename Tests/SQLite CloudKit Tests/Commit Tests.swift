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
        final class `Commits`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test(.timeLimit(.minutes(1)))
            func `a batch asked for while a write is open loses nothing and the change is sent after the commit`() async throws {
                try await seed()
                let engine = syncEngine
                let batch = try await userDatabase.userWrite { db in
                    try Reminder.insert { Reminder(id: 1, title: "Get milk", remindersListID: 1) }.execute(db)
                    return ask(engine)
                }
                #expect(await batch.value == nil)
                try #require(syncEngine.private.state.pendingRecordZoneChanges == [.saveRecord(Reminder.recordID(for: 1))])

                try await syncEngine.process(zoneChangesIn: .private)

                let saved = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))
                #expect(saved.encryptedValues["title"] as? String == "Get milk")
            }

            @Test(.timeLimit(.minutes(1)))
            func `an update is never sent with its old values`() async throws {
                try await seed()
                try await userDatabase.userWrite { db in
                    try Reminder.insert { Reminder(id: 1, title: "Get milk", remindersListID: 1) }.execute(db)
                }
                try await syncEngine.process(zoneChangesIn: .private)
                let engine = syncEngine
                let batch = try await userDatabase.userWrite { db in
                    try Reminder.find(1).update { $0.title = "Get bread" }.execute(db)
                    return ask(engine)
                }
                let titles = await batch.value?.recordsToSave.map { $0.encryptedValues["title"] as? String }
                #expect(titles == nil)
                try #require(syncEngine.private.state.pendingRecordZoneChanges == [.saveRecord(Reminder.recordID(for: 1))])

                try await syncEngine.process(zoneChangesIn: .private)

                let saved = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))
                #expect(saved.encryptedValues["title"] as? String == "Get bread")
            }

            @Test(.timeLimit(.minutes(1)))
            func `a rolled-back transaction queues nothing`() async throws {
                try await seed()
                try await userDatabase.database.withRollback { db in
                    try Reminder.insert { Reminder(id: 1, title: "Get milk", remindersListID: 1) }.execute(db)
                }

                #expect(syncEngine.private.state.pendingRecordZoneChanges.isEmpty)
                #expect(try await takeUnconfirmedChanges().isEmpty)
            }

            @Test(.timeLimit(.minutes(1)))
            func `a rollback to a savepoint queues only what was kept`() async throws {
                try await seed()
                try await userDatabase.userWrite { db in
                    try Reminder.insert { Reminder(id: 1, title: "Get milk", remindersListID: 1) }.execute(db)
                    try db.savepoint {
                        try Reminder.insert { Reminder(id: 2, title: "Get bread", remindersListID: 1) }.execute(db)
                        return .rollback
                    }
                }

                #expect(syncEngine.private.state.pendingRecordZoneChanges == [.saveRecord(Reminder.recordID(for: 1))])
                try await syncEngine.process(zoneChangesIn: .private)
                #expect(try await takeUnconfirmedChanges().isEmpty)
                #expect(await syncEngine.private.database.access { $0.storage[Reminder.recordID(for: 2).zoneID]?.records[Reminder.recordID(for: 2)] == nil })
            }

            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
            private func seed() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed { Checklist(id: 1, title: "Groceries") }
                }
                try await syncEngine.process(zoneChangesIn: .private)
            }
        }
    }

    private func ask(_ engine: SQLite.Sync.Engine) -> Task<CKSyncEngine.RecordZoneChangeBatch?, Never> {
        let asked = DispatchSemaphore(value: 0)
        let batch = Task {
            defer { asked.signal() }
            return await engine.nextRecordZoneChangeBatch(syncEngine: engine.private)
        }
        #expect(asked.wait(timeout: .now() + .seconds(10)) == .success)
        return batch
    }
#endif
