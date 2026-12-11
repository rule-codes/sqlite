#if CloudKit
    #if canImport(CloudKit)
        import SQLite_SQL

        extension SQLite.Sync.Engine.Schema {
            package enum Reason {
                case cycleDetected
                case invalidForeignKey(ForeignKey)
                case invalidForeignKeyAction(ForeignKey)
                case invalidTableName(String)
                case metadatabaseMismatch(attachedPath: String, syncEngineConfiguredPath: String)
                case noCloudKitContainer
                case nonNullColumnsWithoutDefault(tableName: String, columnNames: [String])
                case unknown
                case uniquenessConstraint
            }
        }
    #endif
#endif
