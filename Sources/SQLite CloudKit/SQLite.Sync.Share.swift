#if CloudKit
    #if canImport(CloudKit)
        public import SQLite
        public import SQLite_SQL
        public import CloudKit
        import Synchronization
        public import SQL
        import SQL_Macros

        extension SQLite.Sync {
            // UNFROZEN: its container is internal, so its layout cannot be part of the ABI.
            public struct Share: Hashable, Identifiable, Sendable {
                let container: any CloudContainer
                public let share: CKShare
            }
        }

        extension SQLite.Sync.Share {
            public var id: CKRecord.ID { share.recordID }

            public static func == (lhs: Self, rhs: Self) -> Bool {
                lhs.container === rhs.container && lhs.share == rhs.share
            }

            public func hash(into hasher: inout Hasher) {
                hasher.combine(ObjectIdentifier(container))
                hasher.combine(share)
            }
        }

        extension SQLite.Sync.Engine {
            public func share<T: SQL.Keyed.Table>(
                record: T,
                configure: @Sendable (CKShare) -> Void
            ) async throws(SQLite.Sync.Engine.Error) -> SQLite.Sync.Share
            where T.Definition.PrimaryKey.QueryOutput: SQLite.Sync.Identifier {
                guard isRunning
                else {
                    throw Error.sharing(
                        Error.Sharing(
                            reason: .syncEngineNotRunning,
                            debugDescription: """
                                Sync engine is not running. Make sure engine is running by invoking the 'start()' \
                                method, or using the 'start' argument when initializing the engine.
                                """
                        )
                    )
                }
                guard registry[T.primary.name] != nil
                else {
                    throw Error.sharing(
                        Error.Sharing(
                            table: T.primary.name,
                            primaryKey: record.primaryKey.text,
                            reason: .recordTableNotSynchronized,
                            debugDescription: """
                                Table is not shareable: table type not passed to 'tables' parameter of \
                                'SQLite.Sync.Engine.init'.
                                """
                        )
                    )
                }
                if let foreignKeys = foreignKeysByTableName[T.primary.name], !foreignKeys.isEmpty {
                    throw Error.sharing(
                        Error.Sharing(
                            table: T.primary.name,
                            primaryKey: record.primaryKey.text,
                            reason: .recordNotRoot(foreignKeys.map(\.table)),
                            debugDescription: """
                                Only root records are shareable, but parent record(s) detected via foreign key(s).
                                """
                        )
                    )
                }
                guard !registry.privates.contains(T.primary.name)
                else {
                    throw Error.sharing(
                        Error.Sharing(
                            table: T.primary.name,
                            primaryKey: record.primaryKey.text,
                            reason: .recordTablePrivate,
                            debugDescription: """
                                Private tables are not shareable: table type passed to 'privateTables' parameter of \
                                'SQLite.Sync.Engine.init'.
                                """
                        )
                    )
                }
                let recordName = record.recordName
                let lastKnownServerRecord = try await Error.lift { [text = record.primaryKey.text] in
                    let lastKnownServerRecord =
                        try await metadatabase.read { db in
                            try SQLite.Sync.Metadata
                                .where { $0.recordName.eq(recordName) }
                                .select(\._lastKnownServerRecordAllFields)
                                .fetch.one(db)
                                .flatMap { $0 }
                        }
                    guard let lastKnownServerRecord
                    else {
                        throw Error.sharing(
                            Error.Sharing(
                                table: T.primary.name,
                                primaryKey: text,
                                reason: .recordMetadataNotFound,
                                debugDescription: """
                                    No sync metadata found for record. Has the record been saved to the database \
                                    and synchronized to iCloud? Invoke 'SQLite.Sync.Engine.send()' to force \
                                    synchronization.
                                    """
                            )
                        )
                    }
                    return try await retrying {
                        try await container.database(for: lastKnownServerRecord.recordID)
                            .record(for: lastKnownServerRecord.recordID)
                    }
                }

                var existingShare: CKShare? {
                    get async throws(SQLite.Sync.Engine.Error) {
                        let share = try await metadatabase.read { db in
                            try SQLite.Sync.Metadata
                                .find(lastKnownServerRecord.recordID)
                                .select(\.share)
                                .fetch.one(db)
                                .flatMap { $0 }
                        }
                        guard let shareRecordID = share?.recordID
                        else {
                            return nil
                        }
                        do throws(Error) {
                            return try await retrying {
                                try await container.database(for: lastKnownServerRecord.recordID)
                                    .record(for: shareRecordID)
                            } as? CKShare
                        } catch .cloudKit(let error) where error.code == .unknownItem {
                            return nil
                        }
                    }
                }

                let sharedRecord =
                    try await existingShare
                    ?? CKShare(
                        rootRecord: lastKnownServerRecord,
                        shareID: CKRecord.ID(
                            recordName: "share-\(recordName)",
                            zoneID: lastKnownServerRecord.recordID.zoneID
                        )
                    )

                configure(sharedRecord)
                let (saveResults, _) = try await retrying {
                    try await container.database(for: sharedRecord.recordID).modifyRecords(
                        saving: [sharedRecord, lastKnownServerRecord],
                        deleting: []
                    )
                }
                var savedShare: CKShare?
                var savedRootRecord: CKRecord?
                for result in saveResults.values {
                    let record = try Error.lift { try result.get() }
                    if record.recordID == sharedRecord.recordID { savedShare = record as? CKShare }
                    if record.recordID == lastKnownServerRecord.recordID { savedRootRecord = record }
                }
                guard let savedShare, let savedRootRecord
                else {
                    throw Error.sharing(
                        Error.Sharing(
                            table: T.primary.name,
                            primaryKey: record.primaryKey.text,
                            reason: .shareCouldNotBeCreated,
                            debugDescription: """
                                A 'CKShare' could not be created in iCloud.
                                """
                        )
                    )
                }
                try await userDatabase.write { db in
                    try SQLite.Sync.Metadata
                        .where { $0.recordName.eq(recordName) }
                        .update {
                            $0.setLastKnownServerRecord(savedRootRecord)
                            $0.share = #bind(savedShare)
                        }
                        .execute(db)
                }

                return SQLite.Sync.Share(container: container, share: savedShare)
            }

            public func unshare<T: SQL.Keyed.Table>(record: T) async throws(SQLite.Sync.Engine.Error)
            where T.Definition.PrimaryKey.QueryOutput: SQLite.Sync.Identifier {
                let share = try await metadatabase.read { [recordName = record.recordName] db in
                    try SQLite.Sync.Metadata
                        .where { $0.recordName.eq(recordName) }
                        .select(\.share)
                        .fetch.one(db)
                        .flatMap { $0 }
                }
                guard let share
                else {
                    throw Error.sharing(
                        Error.Sharing(
                            table: T.primary.name,
                            primaryKey: record.primaryKey.text,
                            reason: .shareNotFound,
                            debugDescription: """
                                No share found associated with record.
                                """
                        )
                    )
                }

                try await unshare(share: share)
            }

            func unshare(share: CKShare) async throws(SQLite.Sync.Engine.Error) {
                guard let database = state.withLock({ $0.engines.private })?.database else { return }
                let result = try await retrying {
                    try await database.modifyRecords(saving: [], deleting: [share.recordID])
                }
                for deleteResult in result.deleteResults.values { try Error.lift { try deleteResult.get() } }
            }

            public func accept(_ metadata: CKShare.Metadata) async throws(SQLite.Sync.Engine.Error) {
                try await accept(ShareMetadata(metadata))
            }
        }
    #endif

#endif
