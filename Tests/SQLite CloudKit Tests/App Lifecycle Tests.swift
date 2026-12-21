#if CloudKit && canImport(CloudKit)
    import CloudKit
    import Foundation
    import SQL
    import SQLite
    import SQLite_SQL
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import Testing
    import Test_Runner_Inline_Snapshot

    extension Notification.Name {
        fileprivate static let resignation = Notification.Name("codes.rule.SQLite.Testing.resignation")
    }

    extension SQLite.Sync.Engine.Fixture {
        @Suite(.timeLimit(.minutes(5)))
        @MainActor
        final class `App lifecycle`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {

            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
            private func waitUntilChangesAreSent() async throws {
                for _ in 0..<240 {
                    if syncEngine.private.state.pendingRecordZoneChanges.isEmpty
                        && syncEngine.shared.state.pendingRecordZoneChanges.isEmpty
                    {
                        return
                    }
                    try await Task.sleep(for: .milliseconds(500))
                }
            }
            @Test func `sends changes when the app moves to the background`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                    }
                }
                syncEngine.send(on: .resignation, of: notificationCenter)
                notificationCenter.post(
                    name: .resignation,
                    object: nil
                )
                try await waitUntilChangesAreSent()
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

            @Test func `sends shared changes when the app moves to the background`() async throws {
                let externalZone = CKRecordZone(
                    zoneID: CKRecordZone.ID(
                        zoneName: "external.zone",
                        ownerName: "external.owner"
                    )
                )
                try await syncEngine.modifyRecordZones(scope: .shared, saving: [externalZone]).notify()

                let remindersListRecord = CKRecord(
                    recordType: Checklist.primary.name,
                    recordID: Checklist.recordID(for: 1, zoneID: externalZone.zoneID)
                )
                remindersListRecord.set(1, forKey: "id", at: now)
                remindersListRecord.set("Personal", forKey: "title", at: now)
                let share = CKShare(
                    rootRecord: remindersListRecord,
                    shareID: CKRecord.ID(
                        recordName: "share-\(remindersListRecord.recordID.recordName)",
                        zoneID: remindersListRecord.recordID.zoneID
                    )
                )

                try await syncEngine
                    .accept(
                        ShareMetadata(
                            containerIdentifier: container.containerIdentifier!,
                            hierarchicalRootRecordID: remindersListRecord.recordID,
                            rootRecord: remindersListRecord,
                            share: share
                        )
                    )

                try await userDatabase.userWrite { db in
                    try db.seed {
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                    }
                }

                syncEngine.send(on: .resignation, of: notificationCenter)

                notificationCenter.post(
                    name: .resignation,
                    object: nil
                )
                try await waitUntilChangesAreSent()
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
                        storage: [
                          [0]: CKRecord(
                            recordID: CKRecord.ID(share-1:remindersLists/external.zone/external.owner),
                            recordType: "cloudkit.share",
                            parent: nil,
                            share: nil
                          ),
                          [1]: CKRecord(
                            recordID: CKRecord.ID(1:reminders/external.zone/external.owner),
                            recordType: "reminders",
                            parent: CKReference(
                              recordID: CKRecord.ID(1:remindersLists/external.zone/external.owner)
                            ),
                            share: nil,
                            id: 1,
                            isCompleted: 0,
                            remindersListID: 1,
                            title: "Get milk"
                          ),
                          [2]: CKRecord(
                            recordID: CKRecord.ID(1:remindersLists/external.zone/external.owner),
                            recordType: "remindersLists",
                            parent: nil,
                            share: CKReference(
                              recordID: CKRecord.ID(share-1:remindersLists/external.zone/external.owner)
                            ),
                            id: 1,
                            title: "Personal"
                          )
                        ]
                      )
                    )
                    """
                }
            }
        }

        @Suite(.timeLimit(.minutes(5)))

        @MainActor
        final class `App lifecycle while not started`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
            init() async throws {
                try await super.init(startImmediately: false)
            }

            @Test func `moving to the background while not running does nothing`() async throws {
                syncEngine.send(on: .resignation, of: notificationCenter)
                notificationCenter.post(
                    name: .resignation,
                    object: nil
                )
                try await Task.sleep(for: .seconds(1))
            }
        }
    }
#endif
