#if CloudKit
    #if canImport(CloudKit)
        import SQLite
        import CloudKit
        import Foundation
        import SQL
        import SQL_Macros

        extension SQL.PrimaryKeyedTable {
            static func metadataTriggers(
                parentForeignKey: ForeignKey?,
                defaultZone: CKRecordZone,
                privateTables: [any SynchronizableTable]
            ) -> [SQLite.TemporaryTrigger<Self>] {
                [
                    afterInsert(
                        parentForeignKey: parentForeignKey,
                        defaultZone: defaultZone,
                        privateTables: privateTables
                    ),
                    afterUpdate(
                        parentForeignKey: parentForeignKey,
                        defaultZone: defaultZone,
                        privateTables: privateTables
                    ),
                    afterDeleteFromUser(
                        parentForeignKey: parentForeignKey,
                        defaultZone: defaultZone,
                        privateTables: privateTables
                    ),
                    afterDeleteFromSyncEngine,
                    afterPrimaryKeyChange(
                        parentForeignKey: parentForeignKey,
                        defaultZone: defaultZone,
                        privateTables: privateTables
                    ),
                ]
            }

            fileprivate static func afterPrimaryKeyChange(
                parentForeignKey: ForeignKey?,
                defaultZone: CKRecordZone,
                privateTables: [any SynchronizableTable]
            ) -> SQLite.TemporaryTrigger<Self> {
                createTemporaryTrigger(
                    "\(String.sqliteCloudKitSchemaName)_after_primary_key_change_on_\(tableName)",
                    ifNotExists: true,
                    after: .update(of: \.primaryKey) { old, new in
                        checkWritePermissions(
                            alias: new,
                            parentForeignKey: parentForeignKey,
                            defaultZone: defaultZone,
                            privateTables: privateTables
                        )
                        SQLite.SyncMetadata
                            .where {
                                $0.recordPrimaryKey.eq(#sql("\(old.primaryKey)"))
                                    && $0.recordType.eq(tableName)
                            }
                            .update { $0._isDeleted = true }
                    } when: { old, new in
                        old.primaryKey.neq(new.primaryKey)
                    }
                )
            }

            fileprivate static func afterInsert(
                parentForeignKey: ForeignKey?,
                defaultZone: CKRecordZone,
                privateTables: [any SynchronizableTable]
            ) -> SQLite.TemporaryTrigger<Self> {
                createTemporaryTrigger(
                    "\(String.sqliteCloudKitSchemaName)_after_insert_on_\(tableName)",
                    ifNotExists: true,
                    after: .insert { new in
                        checkWritePermissions(
                            alias: new,
                            parentForeignKey: parentForeignKey,
                            defaultZone: defaultZone,
                            privateTables: privateTables
                        )
                        SQLite.SyncMetadata.insert(
                            new: new,
                            parentForeignKey: parentForeignKey,
                            defaultZone: defaultZone,
                            privateTables: privateTables
                        )
                    }
                )
            }

            fileprivate static func afterUpdate(
                parentForeignKey: ForeignKey?,
                defaultZone: CKRecordZone,
                privateTables: [any SynchronizableTable]
            ) -> SQLite.TemporaryTrigger<Self> {
                createTemporaryTrigger(
                    "\(String.sqliteCloudKitSchemaName)_after_update_on_\(tableName)",
                    ifNotExists: true,
                    after: .update { _, new in
                        checkWritePermissions(
                            alias: new,
                            parentForeignKey: parentForeignKey,
                            defaultZone: defaultZone,
                            privateTables: privateTables
                        )
                        SQLite.SyncMetadata.insert(
                            new: new,
                            parentForeignKey: parentForeignKey,
                            defaultZone: defaultZone,
                            privateTables: privateTables
                        )
                        SQLite.SyncMetadata.update(
                            new: new,
                            parentForeignKey: parentForeignKey,
                            defaultZone: defaultZone,
                            privateTables: privateTables
                        )
                    }
                )
            }

            fileprivate static func afterDeleteFromUser(
                parentForeignKey: ForeignKey?,
                defaultZone: CKRecordZone,
                privateTables: [any SynchronizableTable]
            )
                -> SQLite.TemporaryTrigger<
                    Self
                >
            {
                createTemporaryTrigger(
                    "\(String.sqliteCloudKitSchemaName)_after_delete_on_\(tableName)_from_user",
                    ifNotExists: true,
                    after: .delete { old in
                        checkWritePermissions(
                            alias: old,
                            parentForeignKey: parentForeignKey,
                            defaultZone: defaultZone,
                            privateTables: privateTables
                        )
                        SQLite.SyncMetadata
                            .where {
                                $0.recordPrimaryKey.eq(#sql("\(old.primaryKey)"))
                                    && $0.recordType.eq(tableName)
                            }
                            .update { $0._isDeleted = true }
                    } when: { _ in
                        !SQLite.SyncEngine.$isSynchronizing
                    }
                )
            }

            fileprivate static var afterDeleteFromSyncEngine: SQLite.TemporaryTrigger<Self> {
                createTemporaryTrigger(
                    "\(String.sqliteCloudKitSchemaName)_after_delete_on_\(tableName)_from_sync_engine",
                    ifNotExists: true,
                    after: .delete { old in
                        SQLite.SyncMetadata
                            .where {
                                $0.recordPrimaryKey.eq(#sql("\(old.primaryKey)"))
                                    && $0.recordType.eq(tableName)
                            }
                            .delete()
                    } when: { _ in
                        SQLite.SyncEngine.$isSynchronizing
                    }
                )
            }
        }

        extension SQLite.SyncMetadata {
            fileprivate static func insert<T: SQL.PrimaryKeyedTable, Name>(
                new: SQL::SQL.TableAlias<T, Name>.TableColumns,
                parentForeignKey: ForeignKey?,
                defaultZone: CKRecordZone,
                privateTables: [any SynchronizableTable]
            ) -> some SQL::SQL.Statement {
                let (parentRecordPrimaryKey, parentRecordType, zoneName, ownerName) = parentFields(
                    alias: new,
                    parentForeignKey: parentForeignKey,
                    defaultZone: defaultZone,
                    privateTables: privateTables
                )
                let defaultZoneName = #sql(
                    "\(text: defaultZone.zoneID.zoneName)",
                    as: String.self
                )
                let defaultOwnerName = #sql(
                    "\(text: defaultZone.zoneID.ownerName)",
                    as: String.self
                )
                return insert {
                    (
                        $0.recordPrimaryKey,
                        $0.recordType,
                        $0.zoneName,
                        $0.ownerName,
                        $0.parentRecordPrimaryKey,
                        $0.parentRecordType
                    )
                } select: {
                    SQL.Select(
                        #sql("\(new.primaryKey)"),
                        T.tableName,
                        zoneName ?? defaultZoneName,
                        ownerName ?? defaultOwnerName,
                        parentRecordPrimaryKey,
                        parentRecordType
                    )
                } onConflictDoUpdate: { _ in
                }
            }

            fileprivate static func update<T: SQL.PrimaryKeyedTable, Name>(
                new: SQL::SQL.TableAlias<T, Name>.TableColumns,
                parentForeignKey: ForeignKey?,
                defaultZone: CKRecordZone,
                privateTables: [any SynchronizableTable]
            ) -> some SQL::SQL.Statement {
                let (parentRecordPrimaryKey, parentRecordType, zoneName, ownerName) = parentFields(
                    alias: new,
                    parentForeignKey: parentForeignKey,
                    defaultZone: defaultZone,
                    privateTables: privateTables
                )
                return Self.where {
                    $0.recordPrimaryKey.eq(#sql("\(new.primaryKey)"))
                        && $0.recordType.eq(T.tableName)
                }
                .update {
                    $0.zoneName = zoneName ?? $0.zoneName
                    $0.ownerName = ownerName ?? $0.ownerName
                    $0.parentRecordPrimaryKey = parentRecordPrimaryKey
                    $0.parentRecordType = parentRecordType
                    $0.userModificationTime = #sql("swiftsqlite_icloud_currentTime()")
                }
            }
        }

        extension SQLite.SyncMetadata {
            static func callbackTriggers(for syncEngine: SQLite.SyncEngine) -> [SQLite.TemporaryTrigger<Self>] {
                [
                    afterInsertTrigger(for: syncEngine),
                    afterZoneUpdateTrigger(),
                    afterUpdateTrigger(for: syncEngine),
                    afterSoftDeleteTrigger(for: syncEngine),
                ]
            }

            fileprivate static func afterInsertTrigger(for syncEngine: SQLite.SyncEngine) -> SQLite.TemporaryTrigger<Self> {
                createTemporaryTrigger(
                    "\(String.sqliteCloudKitSchemaName)_after_insert_on_swiftsqlite_icloud_metadata",
                    ifNotExists: true,
                    after: .insert { new in
                        validate(recordName: new.recordName)
                        #sql(
                            """
                            SELECT \(
                            syncEngine.$didUpdate(
                              recordName: new.recordName,
                              zoneName: new.zoneName,
                              ownerName: new.ownerName,
                              oldZoneName: new.zoneName,
                              oldOwnerName: new.ownerName,
                              descendantRecordNames: #bind(nil)
                            )
                            )
                            """,
                            as: Never.self
                        )
                    } when: { _ in
                        !SQLite.SyncEngine.$isSynchronizing
                    }
                )
            }

            fileprivate static func afterZoneUpdateTrigger() -> SQLite.TemporaryTrigger<Self> {
                createTemporaryTrigger(
                    "\(String.sqliteCloudKitSchemaName)_after_zone_update_on_swiftsqlite_icloud_metadata",
                    ifNotExists: true,
                    after: .update {
                        ($0.zoneName, $0.ownerName)
                    } forEachRow: { _, new in
                        let selfAndDescendantRecordNames = descendantRecordNames(
                            recordName: new.recordName,
                            includeSelf: true
                        ) {
                            $0.select(\.recordName)
                        }
                        SQLite.SyncMetadata
                            .where {
                                $0.recordName.in(selfAndDescendantRecordNames)
                            }
                            .update {
                                $0.zoneName = new.zoneName
                                $0.ownerName = new.ownerName
                                $0.lastKnownServerRecord = #bind(nil)
                                $0._lastKnownServerRecordAllFields = #bind(nil)
                            }
                    } when: { old, new in
                        new.zoneName.neq(old.zoneName) || new.ownerName.neq(old.ownerName)
                    }
                )
            }

            fileprivate static func afterUpdateTrigger(for syncEngine: SQLite.SyncEngine) -> SQLite.TemporaryTrigger<Self> {
                createTemporaryTrigger(
                    "\(String.sqliteCloudKitSchemaName)_after_update_on_swiftsqlite_icloud_metadata",
                    ifNotExists: true,
                    after: .update { old, new in
                        let zoneChanged = new.zoneName.neq(old.zoneName) || new.ownerName.neq(old.ownerName)
                        let descendantRecordNamesJSON = descendantRecordNames(
                            recordName: new.recordName,
                            includeSelf: false
                        ) {
                            $0.select { $0.recordName.jsonGroupArray() }
                        }

                        validate(recordName: new.recordName)
                        #sql(
                            """
                            SELECT \(
                            syncEngine.$didUpdate(
                              recordName: new.recordName,
                              zoneName: new.zoneName,
                              ownerName: new.ownerName,
                              oldZoneName: old.zoneName,
                              oldOwnerName: old.ownerName,
                              descendantRecordNames: SQL.Case().when(zoneChanged, then: descendantRecordNamesJSON)
                            )
                            )
                            """,
                            as: Never.self
                        )
                    } when: { old, new in
                        old._isDeleted.eq(new._isDeleted) && !SQLite.SyncEngine.$isSynchronizing
                    }
                )
            }

            fileprivate static func afterSoftDeleteTrigger(
                for syncEngine: SQLite.SyncEngine
            ) -> SQLite.TemporaryTrigger<Self> {
                createTemporaryTrigger(
                    "\(String.sqliteCloudKitSchemaName)_after_delete_on_swiftsqlite_icloud_metadata",
                    ifNotExists: true,
                    after: .update(of: \._isDeleted) { _, new in
                        #sql(
                            """
                            SELECT \(
                            syncEngine.$didDelete(
                              recordName: new.recordName,
                              record: new.lastKnownServerRecord
                                ?? rootServerRecord(recordName: new.recordName),
                              share: new.share
                            )
                            )
                            """,
                            as: Never.self
                        )
                    } when: { old, new in
                        !old._isDeleted && new._isDeleted && !SQLite.SyncEngine.$isSynchronizing
                    }
                )
            }
        }

        private func parentFields<Base, Name>(
            alias: SQL::SQL.TableAlias<Base, Name>.TableColumns,
            parentForeignKey: ForeignKey?,
            defaultZone: CKRecordZone,
            privateTables: [any SynchronizableTable]
        ) -> (
            parentRecordPrimaryKey: SQL.Expression<String>?,
            parentRecordType: SQL.Expression<String>?,
            zoneName: SQL.Expression<String?>,
            ownerName: SQL.Expression<String?>
        ) {
            let zoneNameOverride: SQL.Expression<String?>
            let ownerNameOverride: SQL.Expression<String?>
            if privateTables.contains(where: { $0.base.tableName == Base.tableName }) {
                zoneNameOverride = #sql("\(text: defaultZone.zoneID.zoneName)")
                ownerNameOverride = #sql("\(text: defaultZone.zoneID.ownerName)")
            } else {
                zoneNameOverride = #sql("NULL")
                ownerNameOverride = #sql("NULL")
            }
            return
                parentForeignKey
                .map { foreignKey in
                    let parentRecordPrimaryKey = #sql(
                        #"\#(type(of: alias).QueryValue.self).\#(quote: foreignKey.from)"#,
                        as: String.self
                    )
                    let parentRecordType = #sql("\(bind: foreignKey.table)", as: String.self)
                    let parentMetadata = SQLite.SyncMetadata.where {
                        $0.recordPrimaryKey.eq(parentRecordPrimaryKey)
                            && $0.recordType.eq(parentRecordType)
                    }
                    return (
                        parentRecordPrimaryKey,
                        parentRecordType,
                        #sql(
                            "coalesce(\(zoneNameOverride), \($currentZoneName()), (\(parentMetadata.select(\.zoneName))))"
                        ),
                        #sql(
                            "coalesce(\(ownerNameOverride), \($currentOwnerName()), (\(parentMetadata.select(\.ownerName))))"
                        )
                    )
                }
                ?? (
                    nil,
                    nil,
                    SQL.Expression($currentZoneName()),
                    SQL.Expression($currentOwnerName())
                )
        }

        private func validate(
            recordName: some SQL.QueryExpression<String>
        ) -> some SQL::SQL.Statement<Never> {
            #sql(
                """
                SELECT RAISE(ABORT, \(text: SQLite.SyncEngine.invalidRecordNameError))
                WHERE NOT \(recordName.isValidCloudKitRecordName)
                """,
                as: Never.self
            )
        }

        private func checkWritePermissions<Base, Name>(
            alias: SQL::SQL.TableAlias<Base, Name>.TableColumns,
            parentForeignKey: ForeignKey?,
            defaultZone: CKRecordZone,
            privateTables: [any SynchronizableTable]
        ) -> some SQL::SQL.Statement<Never> {
            let (parentRecordPrimaryKey, parentRecordType, _, _) = parentFields(
                alias: alias,
                parentForeignKey: parentForeignKey,
                defaultZone: defaultZone,
                privateTables: privateTables
            )

            return SQL.With {
                SQLite.SyncMetadata
                    .where {
                        $0.recordPrimaryKey.is(parentRecordPrimaryKey)
                            && $0.recordType.is(parentRecordType)
                    }
                    .select { RootShare.Columns(parentRecordName: $0.parentRecordName, share: $0.share) }
                    .union(
                        all: true,
                        SQLite.SyncMetadata
                            .select {
                                RootShare.Columns(parentRecordName: $0.parentRecordName, share: $0.share)
                            }
                            .join(RootShare.all) { $0.recordName.is($1.parentRecordName) }
                    )
            } query: {
                RootShare
                    .select { _ in
                        #sql(
                            "RAISE(ABORT, \(text: SQLite.SyncEngine.writePermissionError))",
                            as: Never.self
                        )
                    }
                    .where {
                        !SQLite.SyncEngine.$isSynchronizing
                            && $0.parentRecordName.is(nil)
                            && !$hasPermission($0.share)
                    }
            }
        }

        private func descendantRecordNames<T>(
            recordName: some SQL.QueryExpression<String>,
            includeSelf: Bool,
            select: (SQL.Where<DescendantMetadata>) -> SQL.Select<T, DescendantMetadata, ()>
        ) -> some SQL.Statement<T> {
            SQL.With {
                SQLite.SyncMetadata
                    .where { $0.recordName.eq(recordName) }
                    .select {
                        DescendantMetadata.Columns(recordName: $0.recordName, parentRecordName: #bind(nil))
                    }
                    .union(
                        all: true,
                        SQLite.SyncMetadata
                            .select {
                                DescendantMetadata.Columns(
                                    recordName: $0.recordName,
                                    parentRecordName: $0.parentRecordName
                                )
                            }
                            .join(DescendantMetadata.all) { $0.parentRecordName.eq($1.recordName) }
                    )
            } query: {
                select(
                    DescendantMetadata.where {
                        if !includeSelf {
                            $0.recordName.neq(recordName)
                        }
                    }
                )
            }
        }

        private func rootServerRecord(
            recordName: some SQL.QueryExpression<String>
        ) -> some SQL.QueryExpression<_SystemFieldsRepresentation<CKRecord>?> {
            SQL.With {
                SQLite.SyncMetadata
                    .where { $0.recordName.eq(recordName) }
                    .select { AncestorMetadata.Columns($0) }
                    .union(
                        all: true,
                        SQLite.SyncMetadata
                            .select { AncestorMetadata.Columns($0) }
                            .join(AncestorMetadata.all) { $0.recordName.is($1.parentRecordName) }
                    )
            } query: {
                AncestorMetadata
                    .select(\.lastKnownServerRecord)
                    .where { $0.parentRecordName.is(nil) }
            }
        }

        private func parentLastKnownServerRecord(
            parentRecordPrimaryKey: some SQL.QueryExpression<String?>,
            parentRecordType: some SQL.QueryExpression<String?>
        ) -> some SQL.QueryExpression<_SystemFieldsRepresentation<CKRecord>?> {
            SQLite.SyncMetadata
                .select(\.lastKnownServerRecord)
                .where {
                    $0.recordPrimaryKey.is(parentRecordPrimaryKey)
                        && $0.recordType.is(parentRecordType)
                }
        }

        extension AncestorMetadata.Selection {
            init(_ metadata: SQLite.SyncMetadata.TableColumns) {
                self.init(
                    recordName: metadata.recordName,
                    parentRecordName: metadata.parentRecordName,
                    lastKnownServerRecord: metadata.lastKnownServerRecord
                )
            }
        }

        extension SQL.QueryExpression<String> {
            fileprivate var isValidCloudKitRecordName: some SQL.QueryExpression<Bool> {
                substr(1, 1).neq("_") && octetLength().lte(255) && octetLength().eq(length())
            }
        }

        @Selection
        private struct DescendantMetadata {
            let recordName: String
            let parentRecordName: String?
        }

        @Selection
        private struct AncestorMetadata {
            let recordName: String
            let parentRecordName: String?
            @Column(as: _SystemFieldsRepresentation<CKRecord>?.self)
            let lastKnownServerRecord: CKRecord?
        }

        @Selection
        struct RecordWithRoot {
            let parentRecordName: String?
            let recordName: String
            @Column(as: _SystemFieldsRepresentation<CKRecord>?.self)
            let lastKnownServerRecord: CKRecord?
            let rootRecordName: String
            @Column(as: _SystemFieldsRepresentation<CKRecord>?.self)
            let rootLastKnownServerRecord: CKRecord?
        }

        @Selection
        private struct RootShare {
            let parentRecordName: String?
            @Column(as: _SystemFieldsRepresentation<CKShare>?.self)
            let share: CKShare?
        }
    #endif

#endif
