#if SQL && CloudKit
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
                    @Column("recordPrimaryKey")
                    public let key: String

                    @Column("recordType")
                    public let type: String
                }

                public let id: ID

                public var key: String { id.key }

                public var type: String { id.type }

                @Column("zoneName")
                public let zone: String

                @Column("ownerName")
                public let owner: String

                @Column("recordName", generated: .virtual)
                public let name: String

                @Selection
                @frozen public struct Parent: Hashable, Sendable {
                    @Column("parentRecordPrimaryKey")
                    public let key: String

                    @Column("parentRecordType")
                    public let type: String
                }

                public let parent: Parent?

                @Column("parentRecordName", generated: .virtual)
                public let lineage: String?

                @Column("lastKnownServerRecord", as: SQLite.Sync.Archive.System<CKRecord>?.self)
                public let server: CKRecord?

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
                    server != nil
                }

                public var isShared: Bool {
                    _isShared
                }
            }
        }

        extension SQLite.Sync.Metadata.Definition {
            public var key: SQL.Columns.Stored<SQLite.Sync.Metadata, String> {
                id.key
            }

            public var type: SQL.Columns.Stored<SQLite.Sync.Metadata, String> {
                id.type
            }

            public var hasLastKnownServerRecord: some SQL.Query.Expression<Bool> {
                #sql(
                    """
                    ((\(self._hasLastKnownServerRecord) = 1) AND (\(self.server) OR 1))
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
                self.id = ID(key: recordPrimaryKey, type: recordType)
                self.name = "\(recordPrimaryKey):\(recordType)"
                self.zone = zoneName
                self.owner = ownerName
                if let parentRecordPrimaryKey, let parentRecordType {
                    self.parent = Parent(
                        key: parentRecordPrimaryKey,
                        type: parentRecordType
                    )
                    self.lineage = "\(parentRecordPrimaryKey):\(parentRecordType)"
                } else {
                    self.parent = nil
                    self.lineage = nil
                }
                self.server = lastKnownServerRecord
                self._lastKnownServerRecordAllFields = _lastKnownServerRecordAllFields
                self.share = share
                self._hasLastKnownServerRecord = lastKnownServerRecord != nil
                self._isShared = share != nil
                self.userModificationTime = userModificationTime
                self._isDeleted = false
            }

            package static func find(_ recordID: CKRecord.ID) -> SQL.Where<Self> {
                Self.where {
                    $0.name.eq(recordID.recordName)
                        && $0.zone.eq(recordID.zoneID.zoneName)
                        && $0.owner.eq(recordID.zoneID.ownerName)
                }
            }

            package static func find(all recordIDs: some Swift.Collection<CKRecord.ID>) -> SQL.Where<Self> {
                let condition: ISO.`9075`.`2`.Fragment = recordIDs.map {
                    "(\(bind: $0.recordName), \(bind: $0.zoneID.zoneName), \(bind: $0.zoneID.ownerName))"
                }
                .joined(separator: ", ")
                return Self.where {
                    #sql("(\($0.name), \($0.zone), \($0.owner)) IN (\(condition))")
                }
            }
        }

        extension SQL.Keyed.Table where PrimaryKey.QueryOutput: SQLite.Sync.Identifier {
            @available(*, deprecated, message: "Use 'SQLite.Sync.Metadata.find(record.syncMetadataID)', instead")
            public static func metadata(for primaryKey: PrimaryKey.QueryOutput) -> SQL.Where<SQLite.Sync.Metadata> {
                SQLite.Sync.Metadata.where {
                    #sql(
                        """
                        \($0.key) = \(PrimaryKey(output: primaryKey)) \
                        AND \($0.type) = \(bind: primary.name)
                        """
                    )
                }
            }

            public var syncMetadataID: SQLite.Sync.Metadata.ID {
                SQLite.Sync.Metadata.ID(
                    key: primaryKey.text,
                    type: Self.primary.name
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
                metadata.type.eq(QueryValue.primary.name)
                    && #sql("\(primaryKey)").eq(metadata.key)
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
