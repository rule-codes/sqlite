#if SQL && CloudKit && canImport(CloudKit)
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
    import Testing
    import Test_Runner_Inline_Snapshot

    extension SQLite.Sync.Engine.Fixture {
        @Suite(.timeLimit(.minutes(5)))
        @MainActor
        final class `Asset synchronization`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `uploads bytes as an asset and re-uploads them when they change`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Cover(remindersListID: 1, coverImage: [Byte](utf8: "image"))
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
                            recordID: CKRecord.ID(1:remindersListAssets/zone/__defaultOwner__),
                            recordType: "remindersListAssets",
                            parent: CKReference(
                              recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__)
                            ),
                            share: nil,
                            coverImage_hash: Data(32 bytes),
                            remindersListID: 1,
                            coverImage: CKAsset(
                              fileURL: file:///tmp/6105d6cc76af400325e94d588ce511be5bfdbb73b437dc51eca43917d7a43e3d,
                              dataString: "image"
                            )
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

                #expect(
                    try memory.load(
                        #require(URL(string: "file:///tmp/6105d6cc76af400325e94d588ce511be5bfdbb73b437dc51eca43917d7a43e3d"))
                    ) == Data("image".utf8)
                )

                try await withTime(advancedBy: 1) {
                    try await userDatabase.userWrite { db in
                        try Cover
                            .find(1)
                            .update { $0.coverImage = #bind([Byte](utf8: "new-image")) }
                            .execute(db)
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
                            recordID: CKRecord.ID(1:remindersListAssets/zone/__defaultOwner__),
                            recordType: "remindersListAssets",
                            parent: CKReference(
                              recordID: CKRecord.ID(1:remindersLists/zone/__defaultOwner__)
                            ),
                            share: nil,
                            coverImage_hash: Data(32 bytes),
                            remindersListID: 1,
                            coverImage: CKAsset(
                              fileURL: file:///tmp/97e67a5645969953f1a4cfe2ea75649864ff99789189cdd3f6db03e59f8a8ebf,
                              dataString: "new-image"
                            )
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

                #expect(
                    try memory.load(
                        #require(URL(string: "file:///tmp/97e67a5645969953f1a4cfe2ea75649864ff99789189cdd3f6db03e59f8a8ebf"))
                    ) == Data("new-image".utf8)
                )
            }

            @Test func `stores a received asset as bytes`() async throws {
                let remindersListRecord = CKRecord(
                    recordType: Checklist.primary.name,
                    recordID: Checklist.recordID(for: 1)
                )
                remindersListRecord.set("1", forKey: "id", at: now)
                remindersListRecord.set("Personal", forKey: "title", at: now)

                let fileURL = URL(fileURLWithPath: ProcessInfo.processInfo.globallyUniqueString)
                try memory.save(Data("image".utf8), to: fileURL)
                let remindersListAssetRecord = CKRecord(
                    recordType: Cover.primary.name,
                    recordID: Cover.recordID(for: 1)
                )
                remindersListAssetRecord.set("1", forKey: "id", at: now)
                remindersListAssetRecord.set(
                    asset:
                        CKAsset(fileURL: fileURL),
                    forKey: "coverImage",
                    at: now,
                    files: memory
                )
                remindersListAssetRecord.set("1", forKey: "remindersListID", at: now)
                remindersListAssetRecord.parent = CKRecord.Reference(
                    record: remindersListRecord,
                    action: .none
                )

                try await syncEngine.modifyRecords(
                    scope: .private,
                    saving: [remindersListAssetRecord, remindersListRecord]
                )
                .notify()

                try await userDatabase.read { db in
                    let remindersListAsset = try #require(
                        try Cover.find(1).fetch.one(db)
                    )
                    #expect(remindersListAsset.coverImage == [Byte](utf8: "image"))
                }
            }

            @Test func `stores a received asset over existing local bytes`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Cover(remindersListID: 1, coverImage: [Byte](utf8: "image"))
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                try await withTime(advancedBy: 1) {
                    let fileURL = URL(fileURLWithPath: ProcessInfo.processInfo.globallyUniqueString)
                    try memory.save(Data("new-image".utf8), to: fileURL)
                    let remindersListAssetRecord = try await syncEngine.private.database.record(
                        for: Cover.recordID(for: 1)
                    )
                    remindersListAssetRecord.set(
                        asset:
                            CKAsset(fileURL: fileURL),
                        forKey: "coverImage",
                        at: now,
                        files: memory
                    )
                    try await syncEngine.modifyRecords(
                        scope: .private,
                        saving: [remindersListAssetRecord]
                    )
                    .notify()
                }

                try await userDatabase.read { db in
                    let remindersListAsset = try #require(
                        try Cover.find(1).fetch.one(db)
                    )
                    #expect(remindersListAsset.coverImage == [Byte](utf8: "new-image"))
                }
            }

            @Test func `keeps the freshest of two received assets`() async throws {
                do {
                    let remindersListRecord = CKRecord(
                        recordType: Checklist.primary.name,
                        recordID: Checklist.recordID(for: 1)
                    )
                    remindersListRecord.set("1", forKey: "id", at: now)
                    remindersListRecord.set("Personal", forKey: "title", at: now)

                    let fileURL = URL(fileURLWithPath: ProcessInfo.processInfo.globallyUniqueString)
                    try memory.save(Data("image".utf8), to: fileURL)
                    let remindersListAssetRecord = CKRecord(
                        recordType: Cover.primary.name,
                        recordID: Cover.recordID(for: 1)
                    )
                    remindersListAssetRecord.set("1", forKey: "id", at: now)
                    remindersListAssetRecord.set(
                        asset:
                            CKAsset(fileURL: fileURL),
                        forKey: "coverImage",
                        at: now,
                        files: memory
                    )
                    remindersListAssetRecord.set("1", forKey: "remindersListID", at: now)
                    remindersListAssetRecord.parent = CKRecord.Reference(
                        record: remindersListRecord,
                        action: .none
                    )

                    try await syncEngine.modifyRecords(
                        scope: .private,
                        saving: [remindersListAssetRecord, remindersListRecord]
                    )
                    .notify()
                }

                try await withTime(advancedBy: 1) {
                    let fileURL = URL(fileURLWithPath: ProcessInfo.processInfo.globallyUniqueString)
                    try memory.save(Data("new-image".utf8), to: fileURL)
                    let remindersListAssetRecord = try await syncEngine.private.database.record(
                        for: Cover.recordID(for: 1)
                    )
                    remindersListAssetRecord.set(
                        asset:
                            CKAsset(fileURL: fileURL),
                        forKey: "coverImage",
                        at: now,
                        files: memory
                    )
                    try await syncEngine.modifyRecords(
                        scope: .private,
                        saving: [remindersListAssetRecord]
                    )
                    .notify()
                }

                try await userDatabase.read { db in
                    let remindersListAsset = try #require(
                        try Cover.find(1).fetch.one(db)
                    )
                    #expect(remindersListAsset.coverImage == [Byte](utf8: "new-image"))
                }
            }

            @Test func `synchronizes an asset received before its parent record`() async throws {
                let remindersListRecord = CKRecord(
                    recordType: Checklist.primary.name,
                    recordID: Checklist.recordID(for: 1)
                )
                remindersListRecord.set("1", forKey: "id", at: now)
                remindersListRecord.set("Personal", forKey: "title", at: now)

                let remindersListAssetRecord = CKRecord(
                    recordType: Cover.primary.name,
                    recordID: Cover.recordID(for: 1)
                )
                remindersListAssetRecord.set("1", forKey: "id", at: now)
                try remindersListAssetRecord.set(
                    bytes: [Byte](utf8: "image"),
                    forKey: "coverImage",
                    at: now,
                    files: memory
                )
                remindersListAssetRecord.set(
                    "1",
                    forKey: "remindersListID",
                    at: now
                )
                remindersListAssetRecord.parent = CKRecord.Reference(
                    record: remindersListRecord,
                    action: .none
                )

                let remindersListModification = try await syncEngine.modifyRecords(
                    scope: .private,
                    saving: [remindersListRecord]
                )
                try await syncEngine.modifyRecords(scope: .private, saving: [remindersListAssetRecord])
                    .notify()
                await remindersListModification.notify()

                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Checklist.all
                } matches: {
                    """
                    ┌─────────────────────┐
                    │ Checklist(          │
                    │   id: 1,            │
                    │   title: "Personal" │
                    │ )                   │
                    └─────────────────────┘
                    """
                }
                await snapshot(as: .rows(in: userDatabase.database, drawing: State.draw)) {
                    Cover.all
                } matches: {
                    """
                    ┌────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
                    │ Cover(                                                                                                                                     │
                    │   remindersListID: 1,                                                                                                                      │
                    │   coverImage: [Byte.Byte(storage: 105), Byte.Byte(storage: 109), Byte.Byte(storage: 97), Byte.Byte(storage: 103), Byte.Byte(storage: 101)] │
                    │ )                                                                                                                                          │
                    └────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
                    """
                }

            }
        }
    }
#endif
