#if SQL && CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import SQLite_CloudKit
        package import SQLite_SQL

        extension SQLite.Sync.Engine.Mock.Database {
            package struct State {
                private var lastRecordChangeTag = 0
                package var storage: [CKRecordZone.ID: SQLite.Sync.Engine.Mock.Database.Zone] = [:]
                package var unreachable = false
                package var refusing: Set<CKRecord.ID> = []
                package var quota = Int.max
                package var failures: [CKError] = []
                package var requested: [CKRecord.ID] = []
                var assets: [Asset.ID: Data] = [:]
                var deletedRecords: [(CKRecord.ID, CKRecord.RecordType, changeTag: Int)] = []
            }
        }

        extension SQLite.Sync.Engine.Mock.Database.State {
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
