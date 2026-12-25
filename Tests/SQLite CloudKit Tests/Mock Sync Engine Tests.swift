#if SQL && CloudKit && canImport(CloudKit)
    import CloudKit
    import SQL
    import SQLite
    import SQLite_SQL
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import Testing

    extension SQLite.Sync.Engine.Fixture {
        @Suite(.timeLimit(.minutes(5)))
        @MainActor
        final class `Mock sync engine`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `fetching changes does not mutate database`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                try await withTime(advancedBy: 30) {
                    try await userDatabase.userWrite { db in
                        try Checklist.find(1).update { $0.title = "Family" }.execute(db)
                    }
                }

                let before = try await syncEngine.private.database.record(
                    for: Checklist.recordID(for: 1)
                )
                #expect(before.userModificationTime == 0)

                try await syncEngine.private.fetchChanges(CKSyncEngine.FetchChangesOptions())

                let after = try await syncEngine.private.database.record(
                    for: Checklist.recordID(for: 1)
                )
                #expect(after.userModificationTime == 0)
                #expect(after.encryptedValues["title"] as? String == "Personal")

                try await syncEngine.process(zoneChangesIn: .private)
            }
        }
    }
#endif
