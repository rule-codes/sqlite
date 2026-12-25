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
        final class `Scoped table synchronization`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `outgoing save lookup includes a scoped-out row`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed { Sliced(id: 1, title: "Important", isDeleted: false) }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                try await userDatabase.userWrite { db in
                    try Sliced.unscoped.find(1).update { $0.isDeleted = true }.execute(db)
                }
                try await syncEngine.process(zoneChangesIn: .private)
                await snapshot(as: .state) {
                    container.privateCloudDatabase
                } matches: {
                    """
                    Database(
                      databaseScope: .private,
                      storage: [
                        [0]: CKRecord(
                          recordID: CKRecord.ID(1:scopedModels/zone/__defaultOwner__),
                          recordType: "scopedModels",
                          parent: nil,
                          share: nil,
                          id: 1,
                          isDeleted: 1,
                          title: "Important"
                        )
                      ]
                    )
                    """
                }
            }

            @Test func `zone deletion removes a scoped-out row`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed { Sliced(id: 1, title: "x", isDeleted: false) }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                try await userDatabase.userWrite { db in
                    try Sliced.unscoped.find(1).update { $0.isDeleted = true }.execute(db)
                }
                try await syncEngine.process(zoneChangesIn: .private)

                try await syncEngine.modifyRecordZones(
                    scope: .private,
                    deleting: [syncEngine.defaultZone.zoneID]
                ).notify()
                try await syncEngine.process(databaseChangesIn: .private)

                try await userDatabase.read { db in
                    try #expect(Sliced.unscoped.fetch.all(db) == [])
                }
            }

            @Test func `encrypted data reset re-uploads a scoped-out row`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed { Sliced(id: 1, title: "x", isDeleted: false) }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                try await userDatabase.userWrite { db in
                    try Sliced.unscoped.find(1).update { $0.isDeleted = true }.execute(db)
                }
                try await syncEngine.process(zoneChangesIn: .private)

                await syncEngine.handleEvent(
                    SQLite.Sync.Engine.Event.fetchedDatabaseChanges(
                        modifications: [],
                        deletions: [(syncEngine.defaultZone.zoneID, .encryptedDataReset)]
                    ),
                    syncEngine: syncEngine.private
                )
                try await syncEngine.process(zoneChangesIn: .private)

                try await userDatabase.read { db in
                    try #expect(Sliced.unscoped.fetch.all(db).count == 1)
                }
            }

            @Test func `server delete removes a scoped-out row`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed { Sliced(id: 1, title: "x", isDeleted: false) }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                try await userDatabase.userWrite { db in
                    try Sliced.unscoped.find(1).update { $0.isDeleted = true }.execute(db)
                }

                try await syncEngine.modifyRecords(
                    scope: .private,
                    deleting: [Sliced.recordID(for: 1)]
                ).notify()
                try await syncEngine.process(zoneChangesIn: .private)

                try await userDatabase.read { db in
                    try #expect(Sliced.unscoped.fetch.all(db) == [])
                }
            }

            @Test func `server modification merges a scoped-out row`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed { Sliced(id: 1, title: "x", isDeleted: false) }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                try await userDatabase.userWrite { db in
                    try Sliced.unscoped.find(1).update { $0.isDeleted = true }.execute(db)
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let serverRecord = CKRecord(
                    recordType: Sliced.primary.name,
                    recordID: Sliced.recordID(for: 1)
                )
                serverRecord["id"] = 1
                serverRecord["title"] = "from-server"
                serverRecord["isDeleted"] = 1
                await syncEngine.handleEvent(
                    SQLite.Sync.Engine.Event.fetchedRecordZoneChanges(
                        modifications: [serverRecord],
                        deletions: []
                    ),
                    syncEngine: syncEngine.private
                )

                try await userDatabase.read { db in
                    let rows = try Sliced.unscoped.fetch.all(db)
                    #expect(rows.count == 1)
                    #expect(rows.first?.isDeleted == true)
                }
            }
        }
    }
#endif
