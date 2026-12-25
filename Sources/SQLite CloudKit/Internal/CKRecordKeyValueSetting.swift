#if SQL && CloudKit
    #if canImport(CloudKit)
        import CloudKit

        extension CKRecordKeyValueSetting {
            subscript(at key: String) -> Int64 {
                get {
                    self["\(CKRecord.modification.key)_\(key)"] as? Int64
                        ?? self["\(CKRecord.modification.legacy)_\(key)"] as? Int64
                        ?? -1
                }
                set {
                    self["\(CKRecord.modification.key)_\(key)"] = max(self[at: key], newValue)
                }
            }
            subscript(hash key: String) -> Data? {
                get { self["\(key)_hash"] as? Data }
                set { self["\(key)_hash"] = newValue }
            }
        }
    #endif
#endif
