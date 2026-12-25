#if SQL && CloudKit && canImport(CloudKit)
    import Byte
    import CloudKit
    import SQL
    import SQLite
    import SQLite_SQL
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import SQLite_Test_Support
    import Synchronization
    import Testing

    extension SQLite.Sync.Engine.Fixture {
        @Suite(.timeLimit(.minutes(5)))
        @MainActor
        final class `Records that wait for a parent`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `are written from what was kept, with their assets, without a new request`() async throws {
                let checklist = CKRecord(recordType: Checklist.primary.name, recordID: Checklist.recordID(for: 1))
                checklist.set(1, forKey: "id", at: now)
                checklist.set("Personal", forKey: "title", at: now)
                let cover = CKRecord(recordType: Cover.primary.name, recordID: Cover.recordID(for: 1))
                cover.set(1, forKey: "remindersListID", at: now)
                try cover.set(bytes: [Byte](utf8: "image"), forKey: "coverImage", at: now, files: memory)
                cover.parent = CKRecord.Reference(record: checklist, action: .none)

                let parent = try await syncEngine.modifyRecords(scope: .private, saving: [checklist])
                try await syncEngine.modifyRecords(scope: .private, saving: [cover]).notify()
                memory.storage.withLock { $0 = [:] }
                await syncEngine.private.database.access { $0.requested = [] }

                await parent.notify()

                #expect(
                    await syncEngine.private.database.access { $0.requested } == [Checklist.recordID(for: 1)]
                )
                try await userDatabase.read { db in
                    let cover = try #require(try Cover.find(1).fetch.one(db))
                    #expect(cover.coverImage == [Byte](utf8: "image"))
                }
            }
        }
    }
#endif
