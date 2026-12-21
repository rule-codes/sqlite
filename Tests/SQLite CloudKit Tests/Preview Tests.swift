#if CloudKit && canImport(CloudKit) && DEBUG && canImport(DeveloperToolsSupport)
    import Dependency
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
        final class `Previews`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
            init() async throws {
                try await super.init(context: .preview)
            }

            @Test func `changes sync automatically in previews`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                    }
                }
                await testClock.cycle(by: .seconds(1))
                await snapshot(as: .state) {
                    container
                } matches: {
                    """
                    Container(
                      privateCloudDatabase: Database(
                        databaseScope: .private,
                        storage: [
                          [0]: CKRecord(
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
            }

            @Test func `deleting in a preview`() async throws {
                @SQLite.Observed.All(database: userDatabase.database) var remindersLists: [Checklist]

                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                    }
                }

                await testClock.cycle(by: .seconds(1))
                try await $remindersLists.load(Checklist.all.star() as SQL.Select<Checklist, Checklist, ()>, database: userDatabase.database)
                #expect(remindersLists.count == 1)
                await snapshot(as: .state) {
                    container
                } matches: {
                    """
                    Container(
                      privateCloudDatabase: Database(
                        databaseScope: .private,
                        storage: [
                          [0]: CKRecord(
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

                try await userDatabase.userWrite { db in
                    try Checklist.delete().execute(db)
                }
                try await $remindersLists.load(Checklist.all.star() as SQL.Select<Checklist, Checklist, ()>, database: userDatabase.database)
                #expect(remindersLists.count == 0)

                await testClock.cycle(by: .seconds(1))
                try await $remindersLists.load(Checklist.all.star() as SQL.Select<Checklist, Checklist, ()>, database: userDatabase.database)
                #expect(remindersLists.count == 0)
                await snapshot(as: .state) {
                    container
                } matches: {
                    """
                    Container(
                      privateCloudDatabase: Database(
                        databaseScope: .private,
                        storage: []
                      ),
                      sharedCloudDatabase: Database(
                        databaseScope: .shared,
                        storage: []
                      )
                    )
                    """
                }
            }
        }
    }
#endif
