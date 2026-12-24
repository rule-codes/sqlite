#if CloudKit
    #if canImport(CloudKit)
        package import Byte
        package import CloudKit
        import Foundation
        package import SQL
        import SQL_Macros
        import SQLite
        package import SQLite_SQL

        @Table("rulecodes_icloud_unsyncedRecordIDs")
        package struct UnsyncedRecordID: Equatable, Sendable {
            // swift-linter:disable:next compound identifier
            // REASON: the name is a column of the stored sync metadata, which existing databases hold.
            package let recordName: String
            // swift-linter:disable:next compound identifier
            // REASON: the name is a column of the stored sync metadata, which existing databases hold.
            package let zoneName: String
            // swift-linter:disable:next compound identifier
            // REASON: the name is a column of the stored sync metadata, which existing databases hold.
            package let ownerName: String
            @Column(as: SQLite.Sync.Archive.All<CKRecord>?.self)
            package let record: CKRecord?
            package let assets: [Byte]?
        }

        extension UnsyncedRecordID {
            package init(recordID: CKRecord.ID) {
                self.init(recordID: recordID, record: nil, assets: nil)
            }

            init(record: CKRecord, files: some SQLite.Sync.Files) {
                var assets: [String: Data] = [:]
                for key in record.allKeys() {
                    guard let asset = record[key] as? CKAsset else { continue }
                    guard let url = asset.fileURL else {
                        self.init(recordID: record.recordID)
                        return
                    }
                    do throws(SQLite.Sync.Engine.Error) {
                        assets[key] = try files.load(url)
                    } catch {
                        self.init(recordID: record.recordID)
                        return
                    }
                }
                do {
                    self.init(
                        recordID: record.recordID,
                        record: record,
                        assets: assets.isEmpty ? nil : [Byte](try PropertyListEncoder().encode(assets))
                    )
                } catch {
                    self.init(recordID: record.recordID)
                }
            }

            private init(recordID: CKRecord.ID, record: CKRecord?, assets: [Byte]?) {
                recordName = recordID.recordName
                zoneName = recordID.zoneID.zoneName
                ownerName = recordID.zoneID.ownerName
                self.record = record
                self.assets = assets
            }

            func restored(files: some SQLite.Sync.Files) -> CKRecord? {
                guard let record = record?.copy() as? CKRecord else { return nil }
                guard let assets else { return record }
                do {
                    for (key, data) in try PropertyListDecoder().decode([String: Data].self, from: Data(assets)) {
                        let url = files.url(hash: [Byte](data).sha256)
                        try files.save(data, to: url)
                        record[key] = CKAsset(fileURL: url)
                    }
                } catch {
                    return nil
                }
                return record
            }

            static func keep(
                _ record: CKRecord,
                files: some SQLite.Sync.Files,
                db: borrowing SQLite.Connection
            ) throws(SQLite.Sync.Engine.Error) {
                try SQLite.Sync.Engine.Error.lift {
                    try Self.find(record.recordID).delete().execute(db)
                    try Self.insert { UnsyncedRecordID(record: record, files: files) }.execute(db)
                }
            }
            package static func find(_ recordID: CKRecord.ID) -> SQL.Where<UnsyncedRecordID> {
                Self.where {
                    $0.recordName.eq(recordID.recordName)
                        && $0.zoneName.eq(recordID.zoneID.zoneName)
                        && $0.ownerName.eq(recordID.zoneID.ownerName)
                }
            }
            package static func find(
                all recordIDs: some Swift.Collection<CKRecord.ID>
            )
                -> SQL.Where<
                    UnsyncedRecordID
                >
            {
                let condition: ISO.`9075`.`2`.Fragment = recordIDs.map {
                    "(\(bind: $0.recordName), \(bind: $0.zoneID.zoneName), \(bind: $0.zoneID.ownerName))"
                }
                .joined(separator: ", ")
                return Self.where {
                    #sql("(\($0.recordName), \($0.zoneName), \($0.ownerName)) IN (\(condition))")
                }
            }
        }

        extension CKRecord.ID {
            convenience init(unsyncedRecordID: UnsyncedRecordID) {
                self.init(
                    recordName: unsyncedRecordID.recordName,
                    zoneID:
                        CKRecordZone
                        .ID(
                            zoneName: unsyncedRecordID.zoneName,
                            ownerName: unsyncedRecordID.ownerName
                        )
                )
            }
        }
    #endif

#endif
