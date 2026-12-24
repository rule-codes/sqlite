#if CloudKit
    #if canImport(CloudKit)
        import SQLite
        import SQLite_SQL
        import CloudKit
        import Foundation
        import SQL
        import SQL_Macros

        extension SQL.Keyed.Table {
            static func metadataTriggers(
                parentForeignKey: ForeignKey?,
                defaultZone: CKRecordZone,
                privates: Set<String>
            ) -> [SQLite.Temporary.Trigger<Self>] {
                [
                    afterInsert(
                        parentForeignKey: parentForeignKey,
                        defaultZone: defaultZone,
                        privates: privates
                    ),
                    afterUpdate(
                        parentForeignKey: parentForeignKey,
                        defaultZone: defaultZone,
                        privates: privates
                    ),
                    afterDeleteFromUser(
                        parentForeignKey: parentForeignKey,
                        defaultZone: defaultZone,
                        privates: privates
                    ),
                    afterDeleteFromSyncEngine,
                    afterPrimaryKeyChange(
                        parentForeignKey: parentForeignKey,
                        defaultZone: defaultZone,
                        privates: privates
                    ),
                ]
            }

            fileprivate static func afterPrimaryKeyChange(
                parentForeignKey: ForeignKey?,
                defaultZone: CKRecordZone,
                privates: Set<String>
            ) -> SQLite.Temporary.Trigger<Self> {
                trigger(
                    "\(String.sqliteCloudKitSchemaName)_after_primary_key_change_on_\(primary.name)",
                    existing: .ignored,
                    after: .update(of: \.primaryKey) { old, new in
                        checkWritePermissions(
                            alias: new,
                            parentForeignKey: parentForeignKey,
                            defaultZone: defaultZone,
                            privates: privates
                        )
                        SQLite.Sync.Metadata
                            .where {
                                $0.recordPrimaryKey.eq(#sql("\(old.primaryKey)"))
                                    && $0.recordType.eq(primary.name)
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
                privates: Set<String>
            ) -> SQLite.Temporary.Trigger<Self> {
                trigger(
                    "\(String.sqliteCloudKitSchemaName)_after_insert_on_\(primary.name)",
                    existing: .ignored,
                    after: .insert { new in
                        checkWritePermissions(
                            alias: new,
                            parentForeignKey: parentForeignKey,
                            defaultZone: defaultZone,
                            privates: privates
                        )
                        SQLite.Sync.Metadata.insert(
                            new: new,
                            parentForeignKey: parentForeignKey,
                            defaultZone: defaultZone,
                            privates: privates
                        )
                        recordFieldTimes(new: new, onlyChanged: false)
                    }
                )
            }

            fileprivate static func afterUpdate(
                parentForeignKey: ForeignKey?,
                defaultZone: CKRecordZone,
                privates: Set<String>
            ) -> SQLite.Temporary.Trigger<Self> {
                trigger(
                    "\(String.sqliteCloudKitSchemaName)_after_update_on_\(primary.name)",
                    existing: .ignored,
                    after: .update { _, new in
                        checkWritePermissions(
                            alias: new,
                            parentForeignKey: parentForeignKey,
                            defaultZone: defaultZone,
                            privates: privates
                        )
                        SQLite.Sync.Metadata.insert(
                            new: new,
                            parentForeignKey: parentForeignKey,
                            defaultZone: defaultZone,
                            privates: privates
                        )
                        SQLite.Sync.Metadata.update(
                            new: new,
                            parentForeignKey: parentForeignKey,
                            defaultZone: defaultZone,
                            privates: privates
                        )
                        recordFieldTimes(new: new, onlyChanged: true)
                    }
                )
            }

            private static func recordFieldTimes<Name>(
                new: SQL::SQL.Aliased<Self, Name>.Definition,
                onlyChanged: Bool
            ) -> some SQL::SQL.Statement {
                var query: ISO.`9075`.`2`.Fragment = """
                    INSERT INTO "\(raw: .sqliteCloudKitSchemaName)_fieldTimes" ("record", "key", "time")
                    SELECT \(new.primaryKey) || \(text: ":\(primary.name)"), "column1", \
                    "rulecodes_icloud_currentTime"()
                    FROM (VALUES
                    """
                query.append(" ")
                for (index, column) in Definition.writable.map(\.name).enumerated() {
                    if index > 0 { query.append(", ") }
                    if onlyChanged {
                        query.append("(\(text: column), \"old\".\(quote: column) IS NOT \"new\".\(quote: column))")
                    } else {
                        query.append("(\(text: column), 1)")
                    }
                }
                query.append(
                    """
                    ) WHERE "column2" AND NOT "rulecodes_icloud_syncEngineIsSynchronizingChanges"() \
                    ON CONFLICT ("record", "key") DO UPDATE SET "time" = "excluded"."time"
                    """
                )
                return #sql(query, as: Never.self)
            }

            fileprivate static func afterDeleteFromUser(
                parentForeignKey: ForeignKey?,
                defaultZone: CKRecordZone,
                privates: Set<String>
            )
                -> SQLite.Temporary.Trigger<
                    Self
                >
            {
                trigger(
                    "\(String.sqliteCloudKitSchemaName)_after_delete_on_\(primary.name)_from_user",
                    existing: .ignored,
                    after: .delete { old in
                        checkWritePermissions(
                            alias: old,
                            parentForeignKey: parentForeignKey,
                            defaultZone: defaultZone,
                            privates: privates
                        )
                        SQLite.Sync.Metadata
                            .where {
                                $0.recordPrimaryKey.eq(#sql("\(old.primaryKey)"))
                                    && $0.recordType.eq(primary.name)
                            }
                            .update { $0._isDeleted = true }
                    } when: { _ in
                        !SQLite.Sync.Engine.$isSynchronizing
                    }
                )
            }

            fileprivate static var afterDeleteFromSyncEngine: SQLite.Temporary.Trigger<Self> {
                trigger(
                    "\(String.sqliteCloudKitSchemaName)_after_delete_on_\(primary.name)_from_sync_engine",
                    existing: .ignored,
                    after: .delete { old in
                        SQLite.Sync.Metadata
                            .where {
                                $0.recordPrimaryKey.eq(#sql("\(old.primaryKey)"))
                                    && $0.recordType.eq(primary.name)
                            }
                            .delete()
                    } when: { _ in
                        SQLite.Sync.Engine.$isSynchronizing
                    }
                )
            }
        }

        extension SQLite.Sync.Metadata {
            fileprivate static func insert<T: SQL.Keyed.Table, Name>(
                new: SQL::SQL.Aliased<T, Name>.Definition,
                parentForeignKey: ForeignKey?,
                defaultZone: CKRecordZone,
                privates: Set<String>
            ) -> some SQL::SQL.Statement {
                let (parentRecordPrimaryKey, parentRecordType, zoneName, ownerName) = parentFields(
                    alias: new,
                    parentForeignKey: parentForeignKey,
                    defaultZone: defaultZone,
                    privates: privates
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
                        T.primary.name,
                        zoneName ?? defaultZoneName,
                        ownerName ?? defaultOwnerName,
                        parentRecordPrimaryKey,
                        parentRecordType
                    )
                } onConflictDoUpdate: { metadata, excluded in
                    metadata._isDeleted = false
                    metadata.zoneName = excluded.zoneName
                    metadata.ownerName = excluded.ownerName
                    metadata.parentRecordPrimaryKey = excluded.parentRecordPrimaryKey
                    metadata.parentRecordType = excluded.parentRecordType
                    metadata.userModificationTime = excluded.userModificationTime
                } where: { metadata, _ in
                    metadata._isDeleted && !SQLite.Sync.Engine.$isSynchronizing
                }
            }

            fileprivate static func update<T: SQL.Keyed.Table, Name>(
                new: SQL::SQL.Aliased<T, Name>.Definition,
                parentForeignKey: ForeignKey?,
                defaultZone: CKRecordZone,
                privates: Set<String>
            ) -> some SQL::SQL.Statement {
                let (parentRecordPrimaryKey, parentRecordType, zoneName, ownerName) = parentFields(
                    alias: new,
                    parentForeignKey: parentForeignKey,
                    defaultZone: defaultZone,
                    privates: privates
                )
                return Self.where {
                    $0.recordPrimaryKey.eq(#sql("\(new.primaryKey)"))
                        && $0.recordType.eq(T.primary.name)
                }
                .update {
                    $0.zoneName = zoneName ?? $0.zoneName
                    $0.ownerName = ownerName ?? $0.ownerName
                    $0.parentRecordPrimaryKey = parentRecordPrimaryKey
                    $0.parentRecordType = parentRecordType
                    $0.userModificationTime = #sql("rulecodes_icloud_currentTime()")
                }
            }
        }

        extension SQLite.Sync.Metadata {
            static func callbackTriggers(for syncEngine: SQLite.Sync.Engine) -> [SQLite.Temporary.Trigger<Self>] {
                [
                    afterInsertTrigger(for: syncEngine),
                    afterZoneUpdateTrigger(),
                    afterUpdateTrigger(for: syncEngine),
                    afterSoftDeleteTrigger(for: syncEngine),
                ]
            }

            fileprivate static func afterInsertTrigger(for syncEngine: SQLite.Sync.Engine) -> SQLite.Temporary.Trigger<Self> {
                trigger(
                    "\(String.sqliteCloudKitSchemaName)_after_insert_on_rulecodes_icloud_metadata",
                    existing: .ignored,
                    after: .insert { new in
                        validate(recordName: new.recordName)
                        SQLite.Sync.Change.saved(new)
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
                        !SQLite.Sync.Engine.$isSynchronizing
                    }
                )
            }

            fileprivate static func afterZoneUpdateTrigger() -> SQLite.Temporary.Trigger<Self> {
                trigger(
                    "\(String.sqliteCloudKitSchemaName)_after_zone_update_on_rulecodes_icloud_metadata",
                    existing: .ignored,
                    after: .update {
                        ($0.zoneName, $0.ownerName)
                    } forEachRow: { _, new in
                        let selfAndDescendantRecordNames = descendantRecordNames(
                            recordName: new.recordName,
                            includeSelf: true
                        ) {
                            $0.select(\.recordName)
                        }
                        SQLite.Sync.Metadata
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

            fileprivate static func afterUpdateTrigger(for syncEngine: SQLite.Sync.Engine) -> SQLite.Temporary.Trigger<Self> {
                trigger(
                    "\(String.sqliteCloudKitSchemaName)_after_update_on_rulecodes_icloud_metadata",
                    existing: .ignored,
                    after: .update { old, new in
                        let zoneChanged = new.zoneName.neq(old.zoneName) || new.ownerName.neq(old.ownerName)
                        let descendantRecordNamesJSON = descendantRecordNames(
                            recordName: new.recordName,
                            includeSelf: false
                        ) {
                            $0.select { $0.recordName.json(group: .kept) }
                        }

                        validate(recordName: new.recordName)
                        SQLite.Sync.Change.moved(from: old, to: new)
                        SQLite.Sync.Change.saved(new)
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
                        (old._isDeleted || !new._isDeleted) && !SQLite.Sync.Engine.$isSynchronizing
                    }
                )
            }

            fileprivate static func afterSoftDeleteTrigger(
                for syncEngine: SQLite.Sync.Engine
            ) -> SQLite.Temporary.Trigger<Self> {
                trigger(
                    "\(String.sqliteCloudKitSchemaName)_after_delete_on_rulecodes_icloud_metadata",
                    existing: .ignored,
                    after: .update(of: \._isDeleted) { _, new in
                        SQLite.Sync.Change.deleted(new)
                        SQLite.Sync.Change.unshared(new)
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
                        !old._isDeleted && new._isDeleted && !SQLite.Sync.Engine.$isSynchronizing
                    }
                )
            }
        }

        private func parentFields<Base, Name>(
            alias: SQL::SQL.Aliased<Base, Name>.Definition,
            parentForeignKey: ForeignKey?,
            defaultZone: CKRecordZone,
            privates: Set<String>
        ) -> (
            parentRecordPrimaryKey: SQL.Expression<String>?,
            parentRecordType: SQL.Expression<String>?,
            zoneName: SQL.Expression<String?>,
            ownerName: SQL.Expression<String?>
        ) {
            let zoneNameOverride: SQL.Expression<String?>
            let ownerNameOverride: SQL.Expression<String?>
            if privates.contains(Base.primary.name) {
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
                    let parentMetadata = SQLite.Sync.Metadata.where {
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
            recordName: some SQL.Query.Expression<String>
        ) -> some SQL::SQL.Statement<Never> {
            #sql(
                """
                SELECT RAISE(ABORT, \(text: SQLite.Sync.Engine.Abort.name))
                WHERE NOT \(recordName.isValidCloudKitRecordName)
                """,
                as: Never.self
            )
        }

        private func checkWritePermissions<Base, Name>(
            alias: SQL::SQL.Aliased<Base, Name>.Definition,
            parentForeignKey: ForeignKey?,
            defaultZone: CKRecordZone,
            privates: Set<String>
        ) -> some SQL::SQL.Statement<Never> {
            let (parentRecordPrimaryKey, parentRecordType, _, _) = parentFields(
                alias: alias,
                parentForeignKey: parentForeignKey,
                defaultZone: defaultZone,
                privates: privates
            )

            return SQL.With {
                SQLite.Sync.Metadata
                    .where {
                        $0.recordPrimaryKey.is(parentRecordPrimaryKey)
                            && $0.recordType.is(parentRecordType)
                    }
                    .select { RootShare.Columns(parentRecordName: $0.parentRecordName, share: $0.share) }
                    .union(
                        .all,
                        SQLite.Sync.Metadata
                            .select {
                                RootShare.Columns(parentRecordName: $0.parentRecordName, share: $0.share)
                            }
                            .join(RootShare.all) { $0.recordName.is($1.parentRecordName) }
                    )
            } query: {
                RootShare
                    .select { _ in
                        #sql(
                            "RAISE(ABORT, \(text: SQLite.Sync.Engine.Abort.permission))",
                            as: Never.self
                        )
                    }
                    .where {
                        !SQLite.Sync.Engine.$isSynchronizing
                            && $0.parentRecordName.is(nil)
                            && !$hasPermission($0.share)
                    }
            }
        }

        private func descendantRecordNames<T>(
            recordName: some SQL.Query.Expression<String>,
            includeSelf: Bool,
            select: (SQL.Where<DescendantMetadata>) -> SQL.Select<T, DescendantMetadata, ()>
        ) -> some SQL.Statement<T> {
            SQL.With {
                SQLite.Sync.Metadata
                    .where { $0.recordName.eq(recordName) }
                    .select {
                        DescendantMetadata.Columns(recordName: $0.recordName, parentRecordName: #bind(nil))
                    }
                    .union(
                        .all,
                        SQLite.Sync.Metadata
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
            recordName: some SQL.Query.Expression<String>
        ) -> some SQL.Query.Expression<SQLite.Sync.Archive.System<CKRecord>?> {
            SQL.With {
                SQLite.Sync.Metadata
                    .where { $0.recordName.eq(recordName) }
                    .select { AncestorMetadata.Columns($0) }
                    .union(
                        .all,
                        SQLite.Sync.Metadata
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
            parentRecordPrimaryKey: some SQL.Query.Expression<String?>,
            parentRecordType: some SQL.Query.Expression<String?>
        ) -> some SQL.Query.Expression<SQLite.Sync.Archive.System<CKRecord>?> {
            SQLite.Sync.Metadata
                .select(\.lastKnownServerRecord)
                .where {
                    $0.recordPrimaryKey.is(parentRecordPrimaryKey)
                        && $0.recordType.is(parentRecordType)
                }
        }

        extension AncestorMetadata.Selection {
            init(_ metadata: SQLite.Sync.Metadata.Definition) {
                self.init(
                    recordName: metadata.recordName,
                    parentRecordName: metadata.parentRecordName,
                    lastKnownServerRecord: metadata.lastKnownServerRecord
                )
            }
        }

        extension SQL.Query.Expression<String> {
            fileprivate var isValidCloudKitRecordName: some SQL.Query.Expression<Bool> {
                substr(1, 1).neq("_") && octets().lte(255) && octets().eq(length())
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
            @Column(as: SQLite.Sync.Archive.System<CKRecord>?.self)
            let lastKnownServerRecord: CKRecord?
        }

        @Selection
        private struct RootShare {
            let parentRecordName: String?
            @Column(as: SQLite.Sync.Archive.System<CKShare>?.self)
            let share: CKShare?
        }
    #endif

#endif
