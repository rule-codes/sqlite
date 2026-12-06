#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import SQLite_SQL

        extension SQLite.Sync.Engine {
            package enum Event: CustomStringConvertible, Sendable {
                case stateUpdate(stateSerialization: CKSyncEngine.State.Serialization)
                case accountChange(changeType: CKSyncEngine.Event.AccountChange.ChangeType)
                case fetchedDatabaseChanges(
                    modifications: [CKRecordZone.ID],
                    deletions: [(zoneID: CKRecordZone.ID, reason: CKDatabase.DatabaseChange.Deletion.Reason)]
                )
                case fetchedRecordZoneChanges(
                    modifications: [CKRecord],
                    deletions: [(recordID: CKRecord.ID, recordType: CKRecord.RecordType)]
                )
                case sentDatabaseChanges(
                    savedZones: [CKRecordZone],
                    failedZoneSaves: [(zone: CKRecordZone, error: CKError)],
                    deletedZoneIDs: [CKRecordZone.ID],
                    failedZoneDeletes: [CKRecordZone.ID: CKError]
                )
                case sentRecordZoneChanges(
                    savedRecords: [CKRecord],
                    failedRecordSaves: [(record: CKRecord, error: CKError)],
                    deletedRecordIDs: [CKRecord.ID],
                    failedRecordDeletes: [CKRecord.ID: CKError]
                )
                case willFetchChanges
                case willFetchRecordZoneChanges(zoneID: CKRecordZone.ID)
                case didFetchChanges
                case didFetchRecordZoneChanges(zoneID: CKRecordZone.ID, error: CKError?)
                case willSendChanges(context: CKSyncEngine.SendChangesContext)
                case didSendChanges(context: CKSyncEngine.SendChangesContext)
            }
        }

        extension SQLite.Sync.Engine.Event {
            package var description: String {
                switch self {
                case .stateUpdate: "stateUpdate"
                case .accountChange: "accountChange"
                case .fetchedDatabaseChanges: "fetchedDatabaseChanges"
                case .fetchedRecordZoneChanges: "fetchedRecordZoneChanges"
                case .sentDatabaseChanges: "sentDatabaseChanges"
                case .sentRecordZoneChanges: "sentRecordZoneChanges"
                case .willFetchChanges: "willFetchChanges"
                case .willFetchRecordZoneChanges: "willFetchRecordZoneChanges"
                case .didFetchRecordZoneChanges: "didFetchRecordZoneChanges"
                case .didFetchChanges: "didFetchChanges"
                case .willSendChanges: "willSendChanges"
                case .didSendChanges: "didSendChanges"
                }
            }
        }
    #endif
#endif
