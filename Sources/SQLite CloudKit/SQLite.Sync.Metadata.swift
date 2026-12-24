#if CloudKit
    #if canImport(CloudKit)
        public import CloudKit
        public import SQL
        import SQL_Macros
        public import SQLite_SQL
        public import Time

        extension SQLite.Sync {
            // UNFROZEN: a record of sync fields that is still being designed.
            @Table("rulecodes_icloud_metadata")
            public struct Metadata: Hashable, Identifiable, Sendable {
                @Selection
                @frozen public struct ID: Hashable, Sendable {
                    // swift-linter:disable:next compound identifier
                    // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                    public let recordPrimaryKey: String

                    // swift-linter:disable:next compound identifier
                    // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                    public let recordType: String
                }

                public let id: ID

                // swift-linter:disable:next compound identifier
                // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                public var recordPrimaryKey: String { id.recordPrimaryKey }

                // swift-linter:disable:next compound identifier
                // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                public var recordType: String { id.recordType }

                // swift-linter:disable:next compound identifier
                // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                public let zoneName: String

                // swift-linter:disable:next compound identifier
                // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                public let ownerName: String

                @Column(generated: .virtual)
                // swift-linter:disable:next compound identifier
                // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                public let recordName: String

                @Selection
                @frozen public struct Parent: Hashable, Sendable {
                    // swift-linter:disable:next compound identifier
                    // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                    public let parentRecordPrimaryKey: String

                    // swift-linter:disable:next compound identifier
                    // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                    public let parentRecordType: String
                }

                // swift-linter:disable:next compound identifier
                // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                public let parentRecordID: Parent?

                // swift-linter:disable:next compound identifier
                // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                public var parentRecordPrimaryKey: String? { parentRecordID?.parentRecordPrimaryKey }

                // swift-linter:disable:next compound identifier
                // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                public var parentRecordType: String? { parentRecordID?.parentRecordType }

                @Column(generated: .virtual)
                // swift-linter:disable:next compound identifier
                // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                public let parentRecordName: String?

                @Column(as: SQLite.Sync.Archive.System<CKRecord>?.self)
                // swift-linter:disable:next compound identifier
                // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                public let lastKnownServerRecord: CKRecord?

                @Column(as: SQLite.Sync.Archive.All<CKRecord>?.self)
                public let _lastKnownServerRecordAllFields: CKRecord?

                @Column(as: SQLite.Sync.Archive.System<CKShare>?.self)
                public let share: CKShare?

                public let _isDeleted: Bool

                @Column("hasLastKnownServerRecord", generated: .virtual)
                public let _hasLastKnownServerRecord: Bool

                @Column("isShared", generated: .virtual)
                fileprivate let _isShared: Bool

                @Column(as: Time.Instant.Offset<Time.Epoch.Unix, Time.Nanosecond>.self)
                public let userModificationTime: Time.Instant

                public var hasLastKnownServerRecord: Bool {
                    lastKnownServerRecord != nil
                }

                public var isShared: Bool {
                    _isShared
                }
            }
        }

        extension SQLite.Sync.Metadata.Definition {
            // swift-linter:disable:next compound identifier
            // REASON: the name is a column of the stored sync metadata, which existing databases hold.
            public var recordPrimaryKey: SQL.Columns.Stored<SQLite.Sync.Metadata, String> {
                id.recordPrimaryKey
            }

            // swift-linter:disable:next compound identifier
            // REASON: the name is a column of the stored sync metadata, which existing databases hold.
            public var recordType: SQL.Columns.Stored<SQLite.Sync.Metadata, String> {
                id.recordType
            }

            // swift-linter:disable:next compound identifier
            // REASON: the name is a column of the stored sync metadata, which existing databases hold.
            public var parentRecordPrimaryKey: SQL.Columns.Stored<SQLite.Sync.Metadata, String?> {
                parentRecordID.parentRecordPrimaryKey
            }

            // swift-linter:disable:next compound identifier
            // REASON: the name is a column of the stored sync metadata, which existing databases hold.
            public var parentRecordType: SQL.Columns.Stored<SQLite.Sync.Metadata, String?> {
                parentRecordID.parentRecordType
            }

            public var hasLastKnownServerRecord: some SQL.Query.Expression<Bool> {
                #sql(
                    """
                    ((\(self._hasLastKnownServerRecord) = 1) AND (\(self.lastKnownServerRecord) OR 1))
                    """
                )
            }

            public var isShared: some SQL.Query.Expression<Bool> {
                #sql(
                    """
                    ((\(self._isShared) = 1) AND (\(self.share) OR 1))
                    """
                )
            }
        }

        extension SQLite.Sync.Metadata {
            package init(
                recordPrimaryKey: String,
                recordType: String,
                zoneName: String,
                ownerName: String,
                parentRecordPrimaryKey: String? = nil,
                parentRecordType: String? = nil,
                lastKnownServerRecord: CKRecord? = nil,
                _lastKnownServerRecordAllFields: CKRecord? = nil,
                share: CKShare? = nil,
                userModificationTime: Time.Instant
            ) {
                self.id = ID(recordPrimaryKey: recordPrimaryKey, recordType: recordType)
                self.recordName = "\(recordPrimaryKey):\(recordType)"
                self.zoneName = zoneName
                self.ownerName = ownerName
                if let parentRecordPrimaryKey, let parentRecordType {
                    self.parentRecordID = Parent(
                        parentRecordPrimaryKey: parentRecordPrimaryKey,
                        parentRecordType: parentRecordType
                    )
                    self.parentRecordName = "\(parentRecordPrimaryKey):\(parentRecordType)"
                } else {
                    self.parentRecordID = nil
                    self.parentRecordName = nil
                }
                self.lastKnownServerRecord = lastKnownServerRecord
                self._lastKnownServerRecordAllFields = _lastKnownServerRecordAllFields
                self.share = share
                self._hasLastKnownServerRecord = lastKnownServerRecord != nil
                self._isShared = share != nil
                self.userModificationTime = userModificationTime
                self._isDeleted = false
            }

            package static func find(_ recordID: CKRecord.ID) -> SQL.Where<Self> {
                Self.where {
                    $0.recordName.eq(recordID.recordName)
                        && $0.zoneName.eq(recordID.zoneID.zoneName)
                        && $0.ownerName.eq(recordID.zoneID.ownerName)
                }
            }

            package static func find(all recordIDs: some Swift.Collection<CKRecord.ID>) -> SQL.Where<Self> {
                let condition: ISO.`9075`.`2`.Fragment = recordIDs.map {
                    "(\(bind: $0.recordName), \(bind: $0.zoneID.zoneName), \(bind: $0.zoneID.ownerName))"
                }
                .joined(separator: ", ")
                return Self.where {
                    #sql("(\($0.recordName), \($0.zoneName), \($0.ownerName)) IN (\(condition))")
                }
            }
        }

        extension SQL.Keyed.Table where PrimaryKey.QueryOutput: SQLite.Sync.Identifier {
            @available(*, deprecated, message: "Use 'SQLite.Sync.Metadata.find(record.syncMetadataID)', instead")
            public static func metadata(for primaryKey: PrimaryKey.QueryOutput) -> SQL.Where<SQLite.Sync.Metadata> {
                SQLite.Sync.Metadata.where {
                    #sql(
                        """
                        \($0.recordPrimaryKey) = \(PrimaryKey(output: primaryKey)) \
                        AND \($0.recordType) = \(bind: primary.name)
                        """
                    )
                }
            }

            public var syncMetadataID: SQLite.Sync.Metadata.ID {
                SQLite.Sync.Metadata.ID(
                    recordPrimaryKey: primaryKey.text,
                    recordType: Self.primary.name
                )
            }

            package static func name(for id: PrimaryKey.QueryOutput) -> String {
                "\(id.text):\(primary.name)"
            }

            var recordName: String {
                Self.name(for: self[keyPath: Self.columns.primaryKey.keyPath])
            }
        }

        extension SQL.Keyed.Definition where PrimaryKey.QueryOutput: SQLite.Sync.Identifier {
            @available(
                *,
                deprecated,
                message: """
                    Join the 'SQLite.Sync.Metadata' table using 'SQLite.Sync.Metadata.id' and 'Table.syncMetadataID', instead.
                    """
            )
            public func hasMetadata(in metadata: SQLite.Sync.Metadata.Definition) -> some SQL.Query.Expression<Bool> {
                metadata.recordType.eq(QueryValue.primary.name)
                    && #sql("\(primaryKey)").eq(metadata.recordPrimaryKey)
            }

            public var syncMetadataID: some SQL.Query.Expression<SQLite.Sync.Metadata.ID> {
                #sql("\(primaryKey), \(bind: QueryValue.primary.name)")
            }
        }

        extension SQL.Keyed.Definition {
            var _recordName: some SQL.Query.Expression<String> {
                #sql("\(primaryKey) || ':' || \(text: QueryValue.primary.name)")
            }
        }
    #endif

#endif
