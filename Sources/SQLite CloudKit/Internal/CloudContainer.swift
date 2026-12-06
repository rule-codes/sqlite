#if CloudKit
    #if canImport(CloudKit)
        public import CloudKit
        package import SQLite_SQL

        package protocol CloudContainer<Database>: AnyObject, Equatable, Hashable, Sendable {
            associatedtype Database: CloudDatabase

            // swift-linter:disable:next untyped throws
            // REASON: CKContainer witnesses this requirement with its own method, which throws CloudKit's errors untyped.
            func accountStatus() async throws -> CKAccountStatus
            var containerIdentifier: String? { get }
            var rawValue: CKContainer { get }
            var privateCloudDatabase: Database { get }
            func accept(_ metadata: ShareMetadata) async throws(SQLite.Sync.Engine.Error) -> CKShare
            static func createContainer(identifier containerIdentifier: String) -> Self
            var sharedCloudDatabase: Database { get }
            func shareMetadata(
                for share: CKShare,
                shouldFetchRootRecord: Bool
            ) async throws(SQLite.Sync.Engine.Error)
                -> ShareMetadata
        }

        package struct ShareMetadata: Hashable {
            package var containerIdentifier: String
            package var hierarchicalRootRecordID: CKRecord.ID?
            package var rootRecord: CKRecord?
            package var share: CKShare
            package var rawValue: CKShare.Metadata?
            package init(rawValue: CKShare.Metadata) {
                self.containerIdentifier = rawValue.containerIdentifier
                self.hierarchicalRootRecordID = rawValue.hierarchicalRootRecordID
                self.rootRecord = rawValue.rootRecord
                self.share = rawValue.share
                self.rawValue = rawValue
            }
            package init(
                containerIdentifier: String,
                hierarchicalRootRecordID: CKRecord.ID?,
                rootRecord: CKRecord?,
                share: CKShare
            ) {
                self.containerIdentifier = containerIdentifier
                self.hierarchicalRootRecordID = hierarchicalRootRecordID
                self.rootRecord = rootRecord
                self.share = share
                self.rawValue = nil
            }
        }

        extension CloudContainer {
            package func database(for recordID: CKRecord.ID) -> any CloudDatabase {
                recordID.zoneID.ownerName == CKCurrentUserDefaultName
                    ? privateCloudDatabase
                    : sharedCloudDatabase
            }
        }

        extension CKContainer: CloudContainer {
            package func accept(_ metadata: ShareMetadata) async throws(SQLite.Sync.Engine.Error) -> CKShare {
                guard let metadata = metadata.rawValue
                else {
                    throw .cloudKit(CKError(.invalidArguments))
                }
                return try await SQLite.Sync.Engine.Error.lift { try await self.accept(metadata) }
            }

            package static func createContainer(identifier containerIdentifier: String) -> Self {
                Self(identifier: containerIdentifier)
            }

            package var rawValue: CKContainer {
                self
            }

            package func shareMetadata(
                for share: CKShare,
                shouldFetchRootRecord: Bool = false
            ) async throws(SQLite.Sync.Engine.Error) -> ShareMetadata {
                try await SQLite.Sync.Engine.Error.lift {
                    try await withCheckedThrowingContinuation { continuation in
                        let operation = CKFetchShareMetadataOperation(shareURLs: [share.url].compactMap(\.self))
                        operation.shouldFetchRootRecord = true
                        operation.perShareMetadataResultBlock = { _, result in
                            continuation.resume(with: result.map(ShareMetadata.init(rawValue:)))
                        }
                        add(operation)
                    }
                }
            }
        }
    #endif

#endif
