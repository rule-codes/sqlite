#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit

        extension MockCloudDatabase {
            struct AssetID: Hashable {
                let recordID: CKRecord.ID
                let key: String
            }
        }
    #endif
#endif
