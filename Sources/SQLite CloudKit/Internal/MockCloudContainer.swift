#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import Synchronization
        package import SQLite_SQL

        package final class MockCloudContainer: CloudContainer {
            package let _accountStatus: Mutex<CKAccountStatus>
            package let containerIdentifier: String?
            package let privateCloudDatabase: MockCloudDatabase
            package let sharedCloudDatabase: MockCloudDatabase

            package init(
                accountStatus: CKAccountStatus = .available,
                containerIdentifier: String?,
                privateCloudDatabase: MockCloudDatabase,
                sharedCloudDatabase: MockCloudDatabase
            ) {
                self._accountStatus = Mutex(accountStatus)
                self.containerIdentifier = containerIdentifier
                self.privateCloudDatabase = privateCloudDatabase
                self.sharedCloudDatabase = sharedCloudDatabase

                guard let containerIdentifier else { return }
                Self.containers.withLock { $0[containerIdentifier] = self }
            }
        }

        extension MockCloudContainer {
            package static let containers = Mutex<[String: MockCloudContainer]>([:])

            package func accountStatus() -> CKAccountStatus {
                _accountStatus.withLock { $0 }
            }

            package var rawValue: CKContainer {
                // swift-linter:disable:next fatal error outside tests
                // REASON: the mock stands in for CloudKit only in previews and tests, where this state is a programming error.
                fatalError("This should never be called in tests.")
            }

            package func accountStatus() async throws -> CKAccountStatus {
                _accountStatus.withLock { $0 }
            }

            package func metadata(
                for share: CKShare,
                shouldFetchRootRecord: Bool
            ) async throws(SQLite.Sync.Engine.Error) -> ShareMetadata {
                let database =
                    share.recordID.zoneID.ownerName == CKCurrentUserDefaultName
                    ? privateCloudDatabase
                    : sharedCloudDatabase

                let rootRecord: CKRecord? = database.state.withLock {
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
                let (saveResults, _) = try SQLite.Sync.Engine.Error.lift {
                    try sharedCloudDatabase.modifyRecords(saving: [metadata.share, rootRecord])
                }
                for saveResult in saveResults.values { _ = try SQLite.Sync.Engine.Error.lift { try saveResult.get() } }
                return metadata.share
            }

            package static func container(
                identifier containerIdentifier: String
            )
                -> MockCloudContainer
            {
                containers.withLock { $0[containerIdentifier] }
                    ?? {
                        let container = MockCloudContainer(
                            accountStatus: .available,
                            containerIdentifier: containerIdentifier,
                            privateCloudDatabase: MockCloudDatabase(databaseScope: .private),
                            sharedCloudDatabase: MockCloudDatabase(databaseScope: .shared)
                        )
                        container.privateCloudDatabase.set(container: container)
                        container.sharedCloudDatabase.set(container: container)
                        return container
                    }()
            }

            package static func == (lhs: MockCloudContainer, rhs: MockCloudContainer) -> Bool {
                lhs === rhs
            }

            package func hash(into hasher: inout Hasher) {
                hasher.combine(ObjectIdentifier(self))
            }
        }
    #endif

#endif
