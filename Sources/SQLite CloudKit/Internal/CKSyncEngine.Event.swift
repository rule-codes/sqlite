#if CloudKit
    #if canImport(CloudKit)
        import CloudKit
        import SQLite_SQL

        extension CKSyncEngine.Event {
            /// This event as the sync engine handles it, or `nil` for an event it does not know.
            var local: SQLite.Sync.Engine.Event? {
                switch self {
                case .stateUpdate(let event):
                    return .stateUpdate(stateSerialization: event.stateSerialization)

                case .accountChange(let event):
                    return .accountChange(changeType: event.changeType)

                case .fetchedDatabaseChanges(let event):
                    return .fetchedDatabaseChanges(
                        modifications: event.modifications.map(\.zoneID),
                        deletions: event.deletions.map { (zoneID: $0.zoneID, reason: $0.reason) }
                    )

                case .fetchedRecordZoneChanges(let event):
                    return .fetchedRecordZoneChanges(
                        modifications: event.modifications.map(\.record),
                        deletions: event.deletions.map {
                            (recordID: $0.recordID, recordType: $0.recordType)
                        }
                    )

                case .sentDatabaseChanges(let event):
                    return .sentDatabaseChanges(
                        savedZones: event.savedZones,
                        failedZoneSaves: event.failedZoneSaves.map { (zone: $0.zone, error: $0.error) },
                        deletedZoneIDs: event.deletedZoneIDs,
                        failedZoneDeletes: event.failedZoneDeletes
                    )

                case .sentRecordZoneChanges(let event):
                    return .sentRecordZoneChanges(
                        savedRecords: event.savedRecords,
                        failedRecordSaves: event.failedRecordSaves.map { (record: $0.record, error: $0.error) },
                        deletedRecordIDs: event.deletedRecordIDs,
                        failedRecordDeletes: event.failedRecordDeletes
                    )

                case .willFetchChanges:
                    return .willFetchChanges

                case .willFetchRecordZoneChanges(let event):
                    return .willFetchRecordZoneChanges(zoneID: event.zoneID)

                case .didFetchChanges:
                    return .didFetchChanges

                case .didFetchRecordZoneChanges(let event):
                    return .didFetchRecordZoneChanges(zoneID: event.zoneID, error: event.error)

                case .willSendChanges(let event):
                    return .willSendChanges(context: event.context)

                case .didSendChanges(let event):
                    return .didSendChanges(context: event.context)

                @unknown default:
                    return nil
                }
            }
        }
    #endif
#endif
