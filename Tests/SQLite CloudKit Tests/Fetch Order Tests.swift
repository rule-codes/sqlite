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
        final class `Fetch order`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test(.timeLimit(.minutes(1)))
            func `an older record fetched after a newer one changes nothing`() async throws {
                try await seed()
                let older = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))
                try await withTime(advancedBy: 10) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.title = "Get bread" }.execute(db)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                let newer = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))

                await syncEngine.handleEvent(
                    .fetchedRecordZoneChanges(modifications: [older], deletions: []),
                    syncEngine: syncEngine.private
                )

                #expect(try await known()?._recordChangeTag == newer._recordChangeTag)
                try await userDatabase.read { db in
                    let reminder = try Reminder.find(1).fetch.one(db)
                    #expect(reminder?.title == "Get bread")
                }
                try await withTime(advancedBy: 20) {
                    try await userDatabase.userWrite { db in
                        try Reminder.find(1).update { $0.title = "Get eggs" }.execute(db)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                #expect(syncEngine.private.state.pendingRecordZoneChanges.isEmpty)
                let saved = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))
                #expect(saved.encryptedValues["title"] as? String == "Get eggs")
            }

            @Test(.timeLimit(.minutes(1)))
            func `a record with the same date as the stored one replaces it`() async throws {
                try await seed()
                let stored = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))

                let fetched = try #require(stored.copy() as? CKRecord)
                fetched._recordChangeTag = 1_000
                await syncEngine.handleEvent(
                    .fetchedRecordZoneChanges(modifications: [fetched], deletions: []),
                    syncEngine: syncEngine.private
                )
                #expect(try await known()?._recordChangeTag == 1_000)

                let saved = try #require(stored.copy() as? CKRecord)
                saved._recordChangeTag = 1_001
                await syncEngine.handleSentRecordZoneChanges(savedRecords: [saved], syncEngine: syncEngine.private)
                #expect(try await known()?._recordChangeTag == 1_001)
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

            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
            private func known() async throws -> CKRecord? {
                try await syncEngine.metadatabase.read { db in
                    try SQLite.Sync.Metadata.find(Reminder.recordID(for: 1)).fetch.one(db)?.lastKnownServerRecord
                }
            }
        }
    }
#endif
