#if CloudKit
    #if canImport(CloudKit)
        import CloudKit

        extension CKRecordKeyValueSetting {
            subscript(at key: String) -> Int64 {
                get {
                    self["\(CKRecord.modificationKey)_\(key)"] as? Int64
                        ?? self["\(CKRecord.legacyModificationKey)_\(key)"] as? Int64
                        ?? -1
                }
                set {
                    self["\(CKRecord.modificationKey)_\(key)"] = max(self[at: key], newValue)
                }
            }
            subscript(hash key: String) -> Data? {
                get { self["\(key)_hash"] as? Data }
                set { self["\(key)_hash"] = newValue }
            }
        }
    #endif
#endif
