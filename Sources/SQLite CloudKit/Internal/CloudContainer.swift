#if CloudKit
    #if canImport(CloudKit)
        public import CloudKit
        package import SQLite_SQL

        package protocol CloudContainer<Database>: AnyObject, Equatable, Hashable, Sendable {
            associatedtype Database: CloudDatabase

            // swift-linter:disable:next untyped throws
            // REASON: CKContainer witnesses this requirement with its own method, which throws CloudKit's errors untyped.
            // swift-linter:disable:next compound identifier
            // REASON: CKContainer witnesses this requirement with its own member of this name.
            func accountStatus() async throws -> CKAccountStatus
            // swift-linter:disable:next compound identifier
            // REASON: CKContainer witnesses this requirement with its own member of this name.
            var containerIdentifier: String? { get }
            var rawValue: CKContainer { get }
            // swift-linter:disable:next compound identifier
            // REASON: CKContainer witnesses this requirement with its own member of this name.
            var privateCloudDatabase: Database { get }
            func accept(_ metadata: ShareMetadata) async throws(SQLite.Sync.Engine.Error) -> CKShare
            static func container(identifier containerIdentifier: String) -> Self
            // swift-linter:disable:next compound identifier
            // REASON: CKContainer witnesses this requirement with its own member of this name.
            var sharedCloudDatabase: Database { get }
            func metadata(
                for share: CKShare,
                shouldFetchRootRecord: Bool
            ) async throws(SQLite.Sync.Engine.Error)
                -> ShareMetadata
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
                guard let metadata = metadata.cloudKit
                else {
                    throw .cloudKit(CKError(.invalidArguments))
                }
                return try await SQLite.Sync.Engine.Error.lift { try await self.accept(metadata) }
            }

            package static func container(identifier containerIdentifier: String) -> Self {
                Self(identifier: containerIdentifier)
            }

            package var rawValue: CKContainer {
                self
            }

            package func metadata(
                for share: CKShare,
                shouldFetchRootRecord: Bool = false
            ) async throws(SQLite.Sync.Engine.Error) -> ShareMetadata {
                try await SQLite.Sync.Engine.Error.lift {
                    try await withCheckedThrowingContinuation { continuation in
                        let operation = CKFetchShareMetadataOperation(shareURLs: [share.url].compactMap(\.self))
                        operation.shouldFetchRootRecord = true
                        operation.perShareMetadataResultBlock = { _, result in
                            continuation.resume(with: result.map { ShareMetadata($0) })
                        }
                        add(operation)
                    }
                }
            }
        }
    #endif

#endif
