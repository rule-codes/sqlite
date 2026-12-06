#if CloudKit
    #if canImport(CloudKit)
        import Byte
        public import CloudKit
        public import SQL
        public import SQLite_SQL

        extension SQLite.Sync {
            /// A CloudKit record stored as its keyed archive: ``System`` keeps its system fields, ``All`` every field.
            public enum Archive {}
        }

        extension SQLite.Sync.Archive {
            /// The record that `bytes` archive, with the change tag the archive kept.
            static func record<Record: CKRecord>(
                _ bytes: [Byte]
            ) throws(SQL.Query.Decoding.Error) -> Record {
                let corrupted = SQL.Query.Decoding.Error.dataCorrupted("\(bytes.count) bytes as \(Record.self)")
                let coder = try { () throws(SQL.Query.Decoding.Error) in
                    do throws(any Swift.Error) {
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

            /// The archive that `encode` writes, with the record's change tag.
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
