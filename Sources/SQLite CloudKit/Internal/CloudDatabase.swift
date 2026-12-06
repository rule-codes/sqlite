#if CloudKit
    #if canImport(CloudKit)
        public import CloudKit

        package protocol CloudDatabase: AnyObject, Hashable, Sendable {
            // swift-linter:disable:next compound identifier
            // REASON: CKDatabase witnesses this requirement with its own member of this name.
            var databaseScope: CKDatabase.Scope { get }

            // swift-linter:disable:next untyped throws
            // REASON: CKDatabase witnesses this requirement with its own method, which throws CloudKit's errors untyped.
            func record(for recordID: CKRecord.ID) async throws -> CKRecord

            func records(
                for ids: [CKRecord.ID],
                desiredKeys: [CKRecord.FieldKey]?
                    // swift-linter:disable:next untyped throws
                    // REASON: CKDatabase witnesses this requirement with its own method, which throws CloudKit's errors untyped.
            ) async throws -> [CKRecord.ID: Result<CKRecord, any Swift.Error>]

            // swift-linter:disable:next compound identifier
            // REASON: the name of CKDatabase's own method, which witnesses this requirement.
            func modifyRecords(
                saving recordsToSave: [CKRecord],
                deleting recordIDsToDelete: [CKRecord.ID],
                savePolicy: CKModifyRecordsOperation.RecordSavePolicy,
                atomically: Bool
                    // swift-linter:disable:next untyped throws
                    // REASON: CKDatabase witnesses this requirement with its own method, which throws CloudKit's errors untyped.
            ) async throws -> (
                saveResults: [CKRecord.ID: Result<CKRecord, any Swift.Error>],
                deleteResults: [CKRecord.ID: Result<Void, any Swift.Error>]
            )

            // swift-linter:disable:next compound identifier
            // REASON: the name of CKDatabase's own method, which witnesses this requirement.
            func modifyRecordZones(
                saving recordZonesToSave: [CKRecordZone],
                deleting recordZoneIDsToDelete: [CKRecordZone.ID]
                    // swift-linter:disable:next untyped throws
                    // REASON: CKDatabase witnesses this requirement with its own method, which throws CloudKit's errors untyped.
            ) async throws -> (
                saveResults: [CKRecordZone.ID: Result<CKRecordZone, any Swift.Error>],
                deleteResults: [CKRecordZone.ID: Result<Void, any Swift.Error>]
            )
        }

        extension CloudDatabase {
            // swift-linter:disable:next compound identifier
            // REASON: the name of CKDatabase's own method, which witnesses this requirement.
            func modifyRecords(
                saving recordsToSave: [CKRecord],
                deleting recordIDsToDelete: [CKRecord.ID]
                    // swift-linter:disable:next untyped throws
                    // REASON: the defaults of CKDatabase's own method, which a protocol requirement cannot declare; it throws what that method throws.
            ) async throws -> (
                saveResults: [CKRecord.ID: Result<CKRecord, any Swift.Error>],
                deleteResults: [CKRecord.ID: Result<Void, any Swift.Error>]
            ) {
                try await modifyRecords(
                    saving: recordsToSave,
                    deleting: recordIDsToDelete,
                    savePolicy: .ifServerRecordUnchanged,
                    atomically: true
                )
            }

            package func records(
                for ids: [CKRecord.ID]
                    // swift-linter:disable:next untyped throws
                    // REASON: the defaults of CKDatabase's own method, which a protocol requirement cannot declare; it throws what that method throws.
            ) async throws -> [CKRecord.ID: Result<CKRecord, any Swift.Error>] {
                try await records(for: ids, desiredKeys: nil)
            }
        }

        extension CKDatabase: CloudDatabase {}
    #endif

#endif
