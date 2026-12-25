#if SQL && CloudKit
    #if DEBUG && canImport(CloudKit)
        import CloudKit
        import TabularData
        import os
        import SQLite_SQL

        extension CKDatabase.DatabaseChange.Deletion.Reason {
            var loggingDescription: String {
                switch self {
                case .deleted: "deleted"
                case .purged: "purged"
                case .encryptedDataReset: "encryptedDataReset"
                @unknown default: "(unknown reason: \(self))"
                }
            }
        }
    #endif
#endif
