#if SQL && CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import SQL
        import SQL_Macros

        @Table("rulecodes_icloud_fieldTimes")
        package struct FieldTime: Equatable {
            package let record: String
            package let key: String
            package let time: Int64
        }

        extension FieldTime {
            package static func find(_ recordID: CKRecord.ID) -> SQL.Where<FieldTime> {
                Self.where { $0.record.eq(recordID.recordName) }
            }
        }
    #endif

#endif
