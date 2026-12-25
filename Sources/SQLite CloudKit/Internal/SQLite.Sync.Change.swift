#if SQL && CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import SQL
        import SQL_Macros
        package import SQLite_SQL

        extension SQLite.Sync {
            @Table("rulecodes_icloud_unconfirmedChanges")
            package struct Change: Equatable, Sendable {
                @Column("recordName")
                package let name: String
                @Column("zoneName")
                package let zone: String
                @Column("ownerName")
                package let owner: String
                @Column("recordType")
                package let type: String
                package let isDeletion: Bool
                package let revision: Int64
            }
        }

        extension SQLite.Sync.Metadata.Definition {
            var unconfirmed: some SQL.Query.Expression<Bool> {
                SQLite.Sync.Change
                    .where {
                        $0.name.eq(name) && $0.zone.eq(zone) && $0.owner.eq(owner)
                    }
                    .exists()
            }
        }

        extension SQLite.Sync.Change {
            package var pending: CKSyncEngine.PendingRecordZoneChange {
                let recordID = CKRecord.ID(
                    recordName: name,
                    zoneID: CKRecordZone.ID(zoneName: zone, ownerName: owner)
                )
                return isDeletion ? .deleteRecord(recordID) : .saveRecord(recordID)
            }

            package static func find(_ recordID: CKRecord.ID) -> SQL.Where<SQLite.Sync.Change> {
                Self.where {
                    $0.name.eq(recordID.recordName)
                        && $0.zone.eq(recordID.zoneID.zoneName)
                        && $0.owner.eq(recordID.zoneID.ownerName)
                }
            }

            static func saved(_ metadata: SQL.Aliased<SQLite.Sync.Metadata, some Any>.Definition) -> some SQL.Statement<Never> {
                record(
                    """
                    SELECT \(metadata.name), \(metadata.zone), \(metadata.owner), \(metadata.type), 0, 1
                    WHERE true
                    """
                )
            }

            static func moved(
                from old: SQL.Aliased<SQLite.Sync.Metadata, some Any>.Definition,
                to new: SQL.Aliased<SQLite.Sync.Metadata, some Any>.Definition
            ) -> some SQL.Statement<Never> {
                record(
                    """
                    SELECT \(old.name), \(old.zone), \(old.owner), \(old.type), 1, 1
                    WHERE \(old.zone) <> \(new.zone) OR \(old.owner) <> \(new.owner)
                    """
                )
            }

            static func deleted(_ metadata: SQL.Aliased<SQLite.Sync.Metadata, some Any>.Definition) -> some SQL.Statement<Never> {
                record(
                    """
                    SELECT \(metadata.name), \(metadata.zone), \(metadata.owner), \(metadata.type), 1, 1
                    WHERE true
                    """
                )
            }

            static func unshared(_ metadata: SQL.Aliased<SQLite.Sync.Metadata, some Any>.Definition) -> some SQL.Statement<Never> {
                record(
                    """
                    SELECT 'share-' || \(metadata.name), \(metadata.zone), \(metadata.owner), \(metadata.type), 1, 1
                    WHERE \(metadata.share) IS NOT NULL
                    """
                )
            }

            private static func record(_ rows: ISO.`9075`.`2`.Fragment) -> some SQL.Statement<Never> {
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
