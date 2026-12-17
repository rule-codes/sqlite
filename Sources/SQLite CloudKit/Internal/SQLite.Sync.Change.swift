#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import SQL
        import SQL_Macros
        package import SQLite_SQL

        extension SQLite.Sync {
            @Table("rulecodes_icloud_unconfirmedChanges")
            package struct Change: Equatable, Sendable {
                // swift-linter:disable:next compound identifier
                // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                package let recordName: String
                // swift-linter:disable:next compound identifier
                // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                package let zoneName: String
                // swift-linter:disable:next compound identifier
                // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                package let ownerName: String
                // swift-linter:disable:next compound identifier
                // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                package let recordType: String
                // swift-linter:disable:next compound identifier
                // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                package let isDeletion: Bool
                package let revision: Int64
            }
        }

        extension SQLite.Sync.Metadata.TableColumns {
            var unconfirmed: some SQL.Query.Expression<Bool> {
                SQLite.Sync.Change
                    .where {
                        $0.recordName.eq(recordName) && $0.zoneName.eq(zoneName) && $0.ownerName.eq(ownerName)
                    }
                    .exists()
            }
        }

        extension SQLite.Sync.Change {
            package var pending: CKSyncEngine.PendingRecordZoneChange {
                let recordID = CKRecord.ID(
                    recordName: recordName,
                    zoneID: CKRecordZone.ID(zoneName: zoneName, ownerName: ownerName)
                )
                return isDeletion ? .deleteRecord(recordID) : .saveRecord(recordID)
            }

            package static func find(_ recordID: CKRecord.ID) -> SQL.Where<SQLite.Sync.Change> {
                Self.where {
                    $0.recordName.eq(recordID.recordName)
                        && $0.zoneName.eq(recordID.zoneID.zoneName)
                        && $0.ownerName.eq(recordID.zoneID.ownerName)
                }
            }

            static func saved(_ metadata: SQL.Aliased<SQLite.Sync.Metadata, some Any>.TableColumns) -> some SQL.Statement<Never> {
                record(
                    """
                    SELECT \(metadata.recordName), \(metadata.zoneName), \(metadata.ownerName), \(metadata.recordType), 0, 1
                    WHERE true
                    """
                )
            }

            static func moved(
                from old: SQL.Aliased<SQLite.Sync.Metadata, some Any>.TableColumns,
                to new: SQL.Aliased<SQLite.Sync.Metadata, some Any>.TableColumns
            ) -> some SQL.Statement<Never> {
                record(
                    """
                    SELECT \(old.recordName), \(old.zoneName), \(old.ownerName), \(old.recordType), 1, 1
                    WHERE \(old.zoneName) <> \(new.zoneName) OR \(old.ownerName) <> \(new.ownerName)
                    """
                )
            }

            static func deleted(_ metadata: SQL.Aliased<SQLite.Sync.Metadata, some Any>.TableColumns) -> some SQL.Statement<Never> {
                record(
                    """
                    SELECT \(metadata.recordName), \(metadata.zoneName), \(metadata.ownerName), \(metadata.recordType), 1, 1
                    WHERE true
                    """
                )
            }

            static func unshared(_ metadata: SQL.Aliased<SQLite.Sync.Metadata, some Any>.TableColumns) -> some SQL.Statement<Never> {
                record(
                    """
                    SELECT 'share-' || \(metadata.recordName), \(metadata.zoneName), \(metadata.ownerName), \(metadata.recordType), 1, 1
                    WHERE \(metadata.share) IS NOT NULL
                    """
                )
            }

            private static func record(_ rows: ISO.`9075`.Fragment) -> some SQL.Statement<Never> {
                #sql(
                    """
                    INSERT INTO "rulecodes_icloud_unconfirmedChanges"
                    ("recordName", "zoneName", "ownerName", "recordType", "isDeletion", "revision")
                    \(rows)
                    ON CONFLICT ("recordName", "zoneName", "ownerName") DO UPDATE SET
                    "isDeletion" = "excluded"."isDeletion", "revision" = "revision" + 1
                    """,
                    as: Never.self
                )
            }
        }
    #endif

#endif
