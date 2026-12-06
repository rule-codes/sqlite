#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit

        extension MockCloudDatabase {
            package struct Zone {
                package var zone: CKRecordZone
                package var records: [CKRecord.ID: CKRecord] = [:]
            }
        }
    #endif
#endif
