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
    import Synchronization
    import Testing

    extension SQLite.Sync.Engine.Fixture {
        @MainActor
        final class `Resends`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test(.timeLimit(.minutes(1)))
            func `a send that iCloud refuses as changed is followed by a send that saves the merged record`() async throws {
                try await seed()
                let record = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))
                record.set("Buy milk", forKey: "title", at: 60_000_000_000)
                _ = try await syncEngine.modifyRecords(scope: .private, saving: [record])
                try await withTime(advancedBy: 30) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.isCompleted = true }.execute(db)
                    }
                }

                try await syncEngine.private.sendChanges(CKSyncEngine.SendChangesOptions())
                await resent()

                #expect(syncEngine.private.sends.load(ordering: .relaxed) == 2)
                #expect(syncEngine.private.state.pendingRecordZoneChanges.isEmpty)
                try await syncEngine.metadatabase.read { db in
                    try #expect(SQLite.Sync.Change.count().fetch.one(db) == 0)
                }
                let saved = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))
                #expect(saved.encryptedValues["title"] as? String == "Buy milk")
                #expect(saved.encryptedValues["isCompleted"] as? Int64 == 1)
                try await userDatabase.read { db in
                    let reminder = try #require(try Reminder.find(1).fetch.one(db))
                    #expect(reminder.title == "Buy milk")
                    #expect(reminder.isCompleted)
                }
            }

            @Test(.timeLimit(.minutes(1)))
            func `a record that iCloud refuses again with nothing saved asks for one further send only`() async throws {
                try await seed()
                await syncEngine.private.database.access { $0.refusing = [Reminder.recordID(for: 1)] }
                try await withTime(advancedBy: 30) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.isCompleted = true }.execute(db)
                    }
                }

                try await syncEngine.private.sendChanges(CKSyncEngine.SendChangesOptions())
                await resent()

                #expect(syncEngine.private.sends.load(ordering: .relaxed) == 2)
                syncEngine.private.state.assertPendingRecordZoneChanges([.saveRecord(Reminder.recordID(for: 1))])
                #expect(try await takeUnconfirmedChanges() == ["1:reminders"])
            }

            @Test(.timeLimit(.minutes(1)))
            func `no further send starts after the engine stops`() async throws {
                try await seed()
                await syncEngine.private.database.access { $0.refusing = [Reminder.recordID(for: 1)] }
                try await withTime(advancedBy: 30) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.isCompleted = true }.execute(db)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                let engine = syncEngine.private
                #expect(!engine.state.pendingRecordZoneChanges.isEmpty)

                syncEngine.stop()
                await syncEngine.handleEvent(.didSendChanges, syncEngine: engine)

                #expect(syncEngine.state.withLock { $0.resends[.private]?.task } == nil)
                #expect(engine.sends.load(ordering: .relaxed) == 0)
            }

            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
            private func seed() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "")
                        Reminder(id: 1, title: "", remindersListID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)
            }

            private func resent() async {
                var awaited: Task<Void, Never>?
                while let task = syncEngine.state.withLock({ $0.resends[.private]?.task }), task != awaited {
                    await task.value
                    awaited = task
                }
            }
        }
    }
#endif
