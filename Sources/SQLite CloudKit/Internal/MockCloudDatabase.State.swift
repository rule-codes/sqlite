#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit

        extension MockCloudDatabase {
            package struct State {
                private var lastRecordChangeTag = 0
                package var storage: [CKRecordZone.ID: Zone] = [:]
                var assets: [AssetID: Data] = [:]
                /// Every deletion with the change tag it was made at, kept so that each device fetching after it
                /// receives it once (a deviation from upstream, which forgets a deletion after its first fetch).
                var deletedRecords: [(CKRecord.ID, CKRecord.RecordType, changeTag: Int)] = []
            }
        }

        extension MockCloudDatabase.State {
            mutating func recordDeletion(_ recordID: CKRecord.ID, _ recordType: CKRecord.RecordType) {
                deletedRecords.append((recordID, recordType, changeTag: nextRecordChangeTag()))
            }

            mutating func nextRecordChangeTag() -> Int {
                lastRecordChangeTag += 1
                return lastRecordChangeTag
            }
        }
    #endif
#endif
