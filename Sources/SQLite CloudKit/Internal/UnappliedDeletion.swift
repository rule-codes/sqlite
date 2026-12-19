#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import SQL
        import SQL_Macros

        @Table("rulecodes_icloud_unappliedDeletions")
        package struct UnappliedDeletion: Equatable {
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
        }

        extension UnappliedDeletion {
            package init(recordID: CKRecord.ID, recordType: String) {
                recordName = recordID.recordName
                zoneName = recordID.zoneID.zoneName
                ownerName = recordID.zoneID.ownerName
                self.recordType = recordType
            }
            package static func find(
                all recordIDs: some Swift.Collection<CKRecord.ID>
            ) -> SQL.Where<UnappliedDeletion> {
                let condition: ISO.`9075`.Fragment = recordIDs.map {
                    "(\(bind: $0.recordName), \(bind: $0.zoneID.zoneName), \(bind: $0.zoneID.ownerName))"
                }
                .joined(separator: ", ")
                return Self.where {
                    #sql("(\($0.recordName), \($0.zoneName), \($0.ownerName)) IN (\(condition))")
                }
            }
            package var recordID: CKRecord.ID {
                CKRecord.ID(
                    recordName: recordName,
                    zoneID: CKRecordZone.ID(zoneName: zoneName, ownerName: ownerName)
                )
            }
        }
    #endif

#endif
