#if CloudKit
    #if canImport(CloudKit)
        import Byte
        package import CloudKit
        public import SQL
        public import SQLite_SQL

        extension SQLite.Sync.Change {
            /// A pending change as the keyed archive of its record's ID and its kind.
            package struct Representation: SQL.Query.Bindable, SQL.Query.Representable {
                // swift-linter:disable:next compound identifier
                // REASON: the name is the requirement of SQL's query representable and bindable protocols it witnesses.
                package var queryOutput: CKSyncEngine.PendingRecordZoneChange

                package init(queryOutput: CKSyncEngine.PendingRecordZoneChange) {
                    self.queryOutput = queryOutput
                }
            }
        }

        extension SQLite.Sync.Change.Representation {
            // swift-linter:disable:next compound identifier
            // REASON: the name is the requirement of SQL's query representable and bindable protocols it witnesses.
            package var queryBinding: ISO.`9075`.Value {
                let archiver = NSKeyedArchiver(requiringSecureCoding: true)
                switch queryOutput {
                case .saveRecord(let recordID):
                    recordID.encode(with: archiver)
                    archiver.encode("saveRecord", forKey: "changeType")

                case .deleteRecord(let recordID):
                    recordID.encode(with: archiver)
                    archiver.encode("deleteRecord", forKey: "changeType")

                // swift-linter:disable:next unknown default
                // REASON: CKSyncEngine.PendingRecordZoneChange is CloudKit's enum, which is not frozen.
                @unknown default:
                    return .invalid(ISO.`9075`.Value.Failure("Unknown pending record zone change: \(queryOutput)"))
                }
                return .blob([Byte](archiver.encodedData))
            }

            package init(decoder: inout some SQL::SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
                let bytes = try [Byte](decoder: &decoder)
                let corrupted = SQL.Query.Decoding.Error.dataCorrupted(
                    "\(bytes.count) bytes as a pending record zone change"
                )
                let coder: NSKeyedUnarchiver
                do throws(any Swift.Error) {
                    coder = try NSKeyedUnarchiver(forReadingFrom: Data(bytes))
                } catch {
                    throw corrupted
                }
                coder.requiresSecureCoding = true
                guard let recordID = CKRecord.ID(coder: coder) else { throw corrupted }
                switch coder.decodeObject(of: NSString.self, forKey: "changeType") as? String {
                case "saveRecord": self.init(queryOutput: .saveRecord(recordID))
                case "deleteRecord": self.init(queryOutput: .deleteRecord(recordID))
                default: throw corrupted
                }
            }
        }
    #endif

#endif
