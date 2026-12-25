#if SQL && CloudKit
    #if canImport(CloudKit)
        import Byte
        import CloudKit
        import SQL
        public import SQLite_SQL

        extension SQLite.Sync {
            public enum Archive {}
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
                if let date = coder.decodeObject(of: NSDate.self, forKey: "_modificationDate") {
                    record._modificationDate = date as Date
                }
                return record
            }

            static func bytes(
                of record: CKRecord,
                _ encode: (NSKeyedArchiver) -> Void
            ) -> ISO.`9075`.`2`.Value {
                let archiver = NSKeyedArchiver(requiringSecureCoding: true)
                encode(archiver)
                if let tag = record._recordChangeTag {
                    archiver.encode(NSNumber(value: tag), forKey: "_recordChangeTag")
                }
                if record.modificationDate == nil, let date = record._modificationDate {
                    archiver.encode(date as NSDate, forKey: "_modificationDate")
                }
                return .blob([Byte](archiver.encodedData))
            }
        }
    #endif
#endif
