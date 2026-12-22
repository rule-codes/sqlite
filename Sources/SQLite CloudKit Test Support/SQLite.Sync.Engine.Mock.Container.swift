#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import SQLite_CloudKit
        package import Synchronization
        package import SQLite_SQL

        extension SQLite.Sync.Engine.Mock {
            package final class Container: CloudContainer {
                package let account: SQLite.Sync.Engine.Mock.Account
                package let containerIdentifier: String?
                package let privateCloudDatabase: SQLite.Sync.Engine.Mock.Database
                package let sharedCloudDatabase: SQLite.Sync.Engine.Mock.Database
                // swift-linter:disable:next lock without reason
                // REASON: a test sets what a metadata request waits for, and concurrent requests read it; no await inside.
                package let holding = Mutex<(@Sendable () async -> Void)?>(nil)

                package init(
                    accountStatus: CKAccountStatus = .available,
                    containerIdentifier: String?,
                    files: some SQLite.Sync.Files = SQLite.Sync.Memory()
                ) {
                    let account = SQLite.Sync.Engine.Mock.Account(status: accountStatus)
                    self.account = account
                    self.containerIdentifier = containerIdentifier
                    self.privateCloudDatabase = SQLite.Sync.Engine.Mock.Database(
                        databaseScope: .private,
                        account: account,
                        files: files
                    )
                    self.sharedCloudDatabase = SQLite.Sync.Engine.Mock.Database(
                        databaseScope: .shared,
                        account: account,
                        files: files
                    )

                    guard let containerIdentifier else { return }
                    Self.containers.withLock { $0[containerIdentifier] = self }
                }
            }
        }

        extension SQLite.Sync.Engine.Mock.Container {
            // swift-linter:disable:next lock without reason
            // REASON: a static registry that container(identifier:), a synchronous requirement of CloudContainer, reads and fills; no await inside.
            package static let containers = Mutex<[String: SQLite.Sync.Engine.Mock.Container]>([:])

            package var rawValue: CKContainer {
                // swift-linter:disable:next fatal error outside tests
                // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                fatalError("This should never be called in tests.")
            }

            package func accountStatus() async throws -> CKAccountStatus {
                account.status.withLock { $0 }
            }

            package func metadata(
                for share: CKShare,
                shouldFetchRootRecord: Bool
            ) async throws(SQLite.Sync.Engine.Error) -> ShareMetadata {
                await holding.withLock { $0 }?()

                let database =
                    share.recordID.zoneID.ownerName == CKCurrentUserDefaultName
                    ? privateCloudDatabase
                    : sharedCloudDatabase

                let rootRecord: CKRecord? = await database.access {
                    $0.storage[share.recordID.zoneID]?.records.values.first { record in
                        record.share?.recordID == share.recordID
                    }?
                    .copy() as? CKRecord
                }

                guard let containerIdentifier
                else { throw .cloudKit(CKError(.badContainer)) }
                return ShareMetadata(
                    containerIdentifier: containerIdentifier,
                    hierarchicalRootRecordID: rootRecord?.recordID,
                    rootRecord: shouldFetchRootRecord ? rootRecord : nil,
                    share: share
                )
            }

            package func accept(_ metadata: ShareMetadata) async throws(SQLite.Sync.Engine.Error) -> CKShare {
                guard let rootRecord = metadata.rootRecord
                else {
                    throw .cloudKit(CKError(.invalidArguments))
                }
                let (saveResults, _) = try await SQLite.Sync.Engine.Error.lift {
                    try await sharedCloudDatabase.modifyRecords(saving: [metadata.share, rootRecord])
                }
                for saveResult in saveResults.values { _ = try SQLite.Sync.Engine.Error.lift { try saveResult.get() } }
                return metadata.share
            }

            package static func container(
                identifier containerIdentifier: String
            )
                -> SQLite.Sync.Engine.Mock.Container
            {
                containers.withLock { $0[containerIdentifier] }
                    ?? SQLite.Sync.Engine.Mock.Container(containerIdentifier: containerIdentifier)
            }

            package static func == (lhs: SQLite.Sync.Engine.Mock.Container, rhs: SQLite.Sync.Engine.Mock.Container) -> Bool {
                lhs === rhs
            }

            package func hash(into hasher: inout Hasher) {
                hasher.combine(ObjectIdentifier(self))
            }
        }
    #endif
#endif
