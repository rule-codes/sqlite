#if CloudKit
    #if canImport(CloudKit)
        import Byte
        import CloudKit
        import SQL
        public import SQLite_SQL

        extension SQLite.Sync {
            @frozen public enum Archive {}
        }

        extension SQLite.Sync.Archive {
            static func record<Record: CKRecord>(
                _ bytes: [Byte]
            ) throws(SQL.Query.Decoding.Error) -> Record {
                let corrupted = SQL.Query.Decoding.Error.dataCorrupted("\(bytes.count) bytes as \(Record.self)")
                let coder = try { () throws(SQL.Query.Decoding.Error) in
                    do {
                        return try NSKeyedUnarchiver(forReadingFrom: Data(bytes))
                    } catch {
                        throw corrupted
                    }
                }()
                coder.requiresSecureCoding = true
                guard let record = Record(coder: coder) else { throw corrupted }
                if let tag = coder.decodeObject(of: NSNumber.self, forKey: "_recordChangeTag")?.intValue {
                    record._recordChangeTag = tag
                }
                return record
            }

            static func bytes(
                of record: CKRecord,
                _ encode: (NSKeyedArchiver) -> Void
            ) -> ISO.`9075`.Value {
                let archiver = NSKeyedArchiver(requiringSecureCoding: true)
                encode(archiver)
                if let tag = record._recordChangeTag {
                    archiver.encode(NSNumber(value: tag), forKey: "_recordChangeTag")
                }
                return .blob([Byte](archiver.encodedData))
            }
        }
    #endif
#endif
