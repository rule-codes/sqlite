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
        final class `Modify records callback`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `deferred callback delivers the latest records`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed { Checklist(id: 1, title: "Original") }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let firstRecord = try await syncEngine.private.database.record(
                    for: Checklist.recordID(for: 1)
                )
                firstRecord.set("First", forKey: "title", at: 30_000_000_000)
                let callback = try await syncEngine.modifyRecords(scope: .private, saving: [firstRecord])

                let secondRecord = try await syncEngine.private.database.record(
                    for: Checklist.recordID(for: 1)
                )
                secondRecord.set("Second", forKey: "title", at: 60_000_000_000)
                _ = try await syncEngine.modifyRecords(scope: .private, saving: [secondRecord])

                await callback.notify()

                let title = try await userDatabase.database.read { db in
                    try Checklist.find(1).select(\.title).fetch.one(db)
                }
                #expect(title == "Second")
            }

            @Test func `deferred callback skips the deletion of a re-saved record`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed { Checklist(id: 1, title: "Original") }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let recordID = Checklist.recordID(for: 1)

                let callback = try await syncEngine.modifyRecords(
                    scope: .private,
                    deleting: [recordID]
                )

                let revivedRecord = CKRecord(
                    recordType: Checklist.primary.name,
                    recordID: recordID
                )
                revivedRecord.set("Revived", forKey: "title", at: 30_000_000_000)
                _ = try await syncEngine.modifyRecords(scope: .private, saving: [revivedRecord])

                await callback.notify()

                let title = try await userDatabase.database.read { db in
                    try Checklist.find(1).select(\.title).fetch.one(db)
                }
                #expect(title == "Original")
            }
        }
    }
#endif
