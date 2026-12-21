#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import SQL
        import SQL_Macros

        @Table("rulecodes_icloud_unreadAssets")
        package struct UnreadAsset: Equatable {
            package let record: String
            package let zone: String
            package let owner: String
            package let field: String
        }

        extension UnreadAsset {
            package init(recordID: CKRecord.ID, field: String) {
                record = recordID.recordName
                zone = recordID.zoneID.zoneName
                owner = recordID.zoneID.ownerName
                self.field = field
            }

            package static func find(_ recordID: CKRecord.ID) -> SQL.Where<UnreadAsset> {
                Self.where {
                    $0.record.eq(recordID.recordName)
                        && $0.zone.eq(recordID.zoneID.zoneName)
                        && $0.owner.eq(recordID.zoneID.ownerName)
                }
            }

            package static func find(_ recordID: CKRecord.ID, field: String) -> SQL.Where<UnreadAsset> {
                Self.where {
                    $0.record.eq(recordID.recordName)
                        && $0.zone.eq(recordID.zoneID.zoneName)
                        && $0.owner.eq(recordID.zoneID.ownerName)
                        && $0.field.eq(field)
                }
            }
        }
    #endif

#endif
