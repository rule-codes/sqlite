#if CloudKit && canImport(CloudKit)
    import Byte
    import CloudKit
    import Foundation
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import SQL_Foundation_Integration
    import SQLite_Test
    import SQLite_Test_Support
    import Synchronization
    import Testing

    extension SQLite.Sync.Engine.Fixture {
        @Suite(.timeLimit(.minutes(5)))
        @MainActor
        final class `Unreadable asset in a nullable column`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
            init() async throws {
                try await super.init(prepareDatabase: { try await recreateCovers($0, nullable: true) })
            }

            @Test func `a fetched record keeps the local bytes`() async throws {
                try await expectFetchKeepsLocalBytes()
            }

            @Test func `a refused save keeps the local bytes`() async throws {
                try await expectRefusedSaveKeepsLocalBytes()
            }

            @Test func `a new row keeps the asset in iCloud after a local edit and a save`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed { Checklist(id: 1, title: "Personal") }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                let fileURL = URL(fileURLWithPath: ProcessInfo.processInfo.globallyUniqueString)
                try await withTime(advancedBy: 1) {
                    let elsewhere = SQLite.Sync.Memory()
                    try elsewhere.save(Data("lost".utf8), to: fileURL)
                    let checklist = try await syncEngine.private.database.record(for: Checklist.recordID(for: 1))
                    let record = CKRecord(recordType: Cover.primary.name, recordID: Cover.recordID(for: 1))
                    record.set("1", forKey: "remindersListID", at: now)
                    record.set(asset: CKAsset(fileURL: fileURL), forKey: "coverImage", at: now, files: elsewhere)
                    record.parent = CKRecord.Reference(record: checklist, action: .none)
                    try await syncEngine.modifyRecords(scope: .private, saving: [record]).notify()
                }
                try await userDatabase.read { db in
                    let cover = try #require(try Cover.find(1).fetch.one(db))
                    #expect(cover.coverImage == nil)
                }
                let fetched = try await syncEngine.private.database.record(for: Cover.recordID(for: 1))

                try await withTime(advancedBy: 1) {
                    try await userDatabase.userWrite { db in
                        try #sql(
                            """
                            UPDATE "remindersListAssets" SET "note" = 'local' WHERE "remindersListID" = 1
                            """
                        )
                        .execute(db)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let saved = try await syncEngine.private.database.record(for: Cover.recordID(for: 1))
                #expect(syncEngine.private.refusals.withLock { $0 }.isEmpty)
                #expect(saved._recordChangeTag != fetched._recordChangeTag)
                #expect((saved["coverImage"] as? CKAsset)?.fileURL?.lastPathComponent == fileURL.lastPathComponent)
            }
        }

        @Suite(.timeLimit(.minutes(5)))
        @MainActor
        final class `Unreadable asset in a NOT NULL column`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
            init() async throws {
                try await super.init(prepareDatabase: { try await recreateCovers($0, nullable: false) })
            }

            @Test func `a fetched record keeps the local bytes`() async throws {
                try await expectFetchKeepsLocalBytes()
            }

            @Test func `a refused save keeps the local bytes`() async throws {
                try await expectRefusedSaveKeepsLocalBytes()
            }
        }
    }

    extension SQLite.Sync.Engine.Fixture {
        // swift-linter:disable:next untyped throws
        // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
        fileprivate func seedCover() async throws {
            try await userDatabase.userWrite { db in
                try db.seed {
                    Checklist(id: 1, title: "Personal")
                    Cover(remindersListID: 1, coverImage: [Byte](utf8: "image"))
                }
            }
            try await syncEngine.process(zoneChangesIn: .private)
        }

        // swift-linter:disable:next untyped throws
        // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
        fileprivate func coverWithUnreadableAsset() async throws -> CKRecord {
            let elsewhere = SQLite.Sync.Memory()
            let fileURL = URL(fileURLWithPath: ProcessInfo.processInfo.globallyUniqueString)
            try elsewhere.save(Data("lost".utf8), to: fileURL)
            let record = try await syncEngine.private.database.record(for: Cover.recordID(for: 1))
            record.set(asset: CKAsset(fileURL: fileURL), forKey: "coverImage", at: now, files: elsewhere)
            return record
        }

        // swift-linter:disable:next untyped throws
        // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
        fileprivate func expectLocalBytesKept() async throws {
            try await userDatabase.read { db in
                let cover = try #require(try Cover.find(1).fetch.one(db))
                #expect(cover.coverImage == [Byte](utf8: "image"))
            }
            try await syncEngine.metadatabase.read { db in
                try #expect(UnsyncedRecordID.find(Cover.recordID(for: 1)).fetch.one(db) == nil)
            }
        }

        // swift-linter:disable:next untyped throws
        // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
        fileprivate func expectFetchKeepsLocalBytes() async throws {
            try await seedCover()
            try await withTime(advancedBy: 1) {
                let record = try await coverWithUnreadableAsset()
                try await syncEngine.modifyRecords(scope: .private, saving: [record]).notify()
            }
            try await expectLocalBytesKept()
        }

        // swift-linter:disable:next untyped throws
        // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
        fileprivate func expectRefusedSaveKeepsLocalBytes() async throws {
            try await seedCover()
            try await withTime(advancedBy: 1) {
                let record = try await coverWithUnreadableAsset()
                _ = try await syncEngine.modifyRecords(scope: .private, saving: [record])
            }
            try await withTime(advancedBy: 1) {
                try await userDatabase.userWrite { db in
                    try #sql(
                        """
                        UPDATE "remindersListAssets" SET "note" = 'local' WHERE "remindersListID" = 1
                        """
                    )
                    .execute(db)
                }
            }
            try await syncEngine.process(zoneChangesIn: .private)
            #expect(syncEngine.private.refusals.withLock { $0 }.contains(.serverRecordChanged))
            try await syncEngine.process(zoneChangesIn: .private)
            try await expectLocalBytesKept()
        }
    }

    // swift-linter:disable:next untyped throws
    // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
    private func recreateCovers(_ userDatabase: UserDatabase, nullable: Bool) async throws {
        try await userDatabase.write { db in
            try #sql(#"DROP TABLE "remindersListAssets""#).execute(db)
            if nullable {
                try #sql(
                    """
                    CREATE TABLE "remindersListAssets" (
                      "remindersListID" INTEGER NOT NULL PRIMARY KEY
                        REFERENCES "remindersLists"("id") ON DELETE CASCADE,
                      "coverImage" BLOB,
                      "note" TEXT NOT NULL DEFAULT ''
                    ) STRICT
                    """
                )
                .execute(db)
            } else {
                try #sql(
                    """
                    CREATE TABLE "remindersListAssets" (
                      "remindersListID" INTEGER NOT NULL PRIMARY KEY
                        REFERENCES "remindersLists"("id") ON DELETE CASCADE,
                      "coverImage" BLOB NOT NULL,
                      "note" TEXT NOT NULL DEFAULT ''
                    ) STRICT
                    """
                )
                .execute(db)
            }
        }
    }
#endif
