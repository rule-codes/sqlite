#if SQL && CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import SQL
        import SQL_Macros

        @Table("rulecodes_icloud_unappliedDeletions")
        package struct UnappliedDeletion: Equatable {
            @Column("recordName")
            package let name: String
            @Column("zoneName")
            package let zone: String
            @Column("ownerName")
            package let owner: String
            @Column("recordType")
            package let type: String
        }

        extension UnappliedDeletion {
            package init(recordID: CKRecord.ID, recordType: String) {
                name = recordID.recordName
                zone = recordID.zoneID.zoneName
                owner = recordID.zoneID.ownerName
                type = recordType
            }
            package static func find(
                all recordIDs: some Swift.Collection<CKRecord.ID>
            ) -> SQL.Where<UnappliedDeletion> {
                let condition: ISO.`9075`.`2`.Fragment = recordIDs.map {
                    "(\(bind: $0.recordName), \(bind: $0.zoneID.zoneName), \(bind: $0.zoneID.ownerName))"
                }
                .joined(separator: ", ")
                return Self.where {
                    #sql("(\($0.name), \($0.zone), \($0.owner)) IN (\(condition))")
                }
            }
            package var id: CKRecord.ID {
                CKRecord.ID(
                    recordName: name,
                    zoneID: CKRecordZone.ID(zoneName: zone, ownerName: owner)
                )
            }
        }
    #endif

#endif
