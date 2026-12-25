#if SQL && CloudKit
    #if canImport(CloudKit)
        import Byte
        import CloudKit
        import SQLite
        import SQLite_SQL
        import Foundation
        import ISO_9075_3
        import Path
        import SQL_Migrations
        import os
        import SQL
        import SQL_Macros

        func defaultMetadatabase(
            logger: Logger,
            url: URL,
            context: SQLite.Sync.Engine.Context
        ) throws(SQLite.Sync.Engine.Error) -> UserDatabase {
            logger.debug(
                """
                Metadatabase connection:
                open "\(url.path(percentEncoded: false))"
                """
            )
            var configuration = SQLite.Configuration()
            configuration.busyTimeout = .seconds(5)
            let path = try SQLite.Sync.Engine.Error.lift { try Path::Path(validating: url.path(percentEncoded: false)) }
            let database = try SQLite.Sync.Engine.Error.lift {
                try SQLite.Database(path: path, configuration: configuration)
            }
            return UserDatabase(database: database)
        }

        private let legacyBookkeeping = "grdb_migrations"

        private let previousSchemaName = "swiftsqlite_icloud"

        private func exists(table: String, in connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Bool {
            let found: [Bool] = try connection.fetchAll(
                "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = \(.text(table))"
            ) { _ throws(ISO.`9075`.`3`.Error) in true }
            return !found.isEmpty
        }

        private func exists(column: String, table: String, in connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Bool {
            let found: [Bool] = try connection.fetchAll(
                "SELECT 1 FROM pragma_table_info(\(.text(table))) WHERE name = \(.text(column))"
            ) { _ throws(ISO.`9075`.`3`.Error) in true }
            return !found.isEmpty
        }

        func prepare(metadatabase connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) {
            var migrator = SQL.Migrator<SQLite.Database>()
            try migrator.migrate(in: connection)
            let applied = try migrator.applied(in: connection)
            let ours = try exists(table: "\(String.sqliteCloudKitSchemaName)_metadata", in: connection)
            let previous = try exists(table: "\(previousSchemaName)_metadata", in: connection)
            if applied.isEmpty, ours || previous, try exists(table: legacyBookkeeping, in: connection) {
                let names = try connection.fetchAll("SELECT \(quote: "identifier") FROM \(quote: legacyBookkeeping)") {
                    row throws(ISO.`9075`.`3`.Error) -> String in
                    guard case .text(let name) = try row.value(at: 0) else { throw .decoding("a migration name") }
                    return name
                }
                for name in names {
                    try migrator.record(name, in: connection)
                }
            }
            migrator.register("Create Metadata Tables") { db throws(ISO.`9075`.`3`.Error) in
                try createMetadataTable(db)
                try #sql(
                    """
                    CREATE TABLE "\(raw: .sqliteCloudKitSchemaName)_recordTypes" (
                      "tableName" TEXT NOT NULL PRIMARY KEY,
                      "schema" TEXT NOT NULL,
                      "tableInfo" TEXT NOT NULL
                    ) STRICT
                    """
                )
                .execute(db)
                try #sql(
                    """
                    CREATE TABLE "\(raw: .sqliteCloudKitSchemaName)_stateSerialization" (
                      "scope" TEXT NOT NULL PRIMARY KEY,
                      "data" TEXT NOT NULL
                    ) STRICT
                    """
                )
                .execute(db)
                try #sql(
                    """
                    CREATE TABLE "\(raw: .sqliteCloudKitSchemaName)_unsyncedRecordIDs" (
                      "recordName" TEXT NOT NULL,
                      "zoneName" TEXT NOT NULL,
                      "ownerName" TEXT NOT NULL,
                      PRIMARY KEY ("recordName", "zoneName", "ownerName")
                    ) STRICT
                    """
                )
                .execute(db)
                try #sql(
                    """
                    CREATE TABLE "\(raw: .sqliteCloudKitSchemaName)_pendingRecordZoneChanges" (
                      "pendingRecordZoneChange" BLOB NOT NULL
                    ) STRICT
                    """
                )
                .execute(db)
            }
            migrator.register("Rename Metadata Tables") { db throws(ISO.`9075`.`3`.Error) in
                let previous = previousSchemaName
                guard try exists(table: "\(previous)_metadata", in: db) else { return }
                for suffix in ["recordTypes", "stateSerialization", "unsyncedRecordIDs", "pendingRecordZoneChanges"] {
                    try #sql(
                        """
                        ALTER TABLE "\(raw: previous)_\(raw: suffix)" RENAME TO "\(raw: .sqliteCloudKitSchemaName)_\(raw: suffix)"
                        """
                    )
                    .execute(db)
                }
                try createMetadataTable(db)
                try #sql(
                    """
                    INSERT INTO "\(raw: .sqliteCloudKitSchemaName)_metadata" (
                      "recordPrimaryKey", "recordType", "zoneName", "ownerName", "parentRecordPrimaryKey",
                      "parentRecordType", "lastKnownServerRecord", "_lastKnownServerRecordAllFields", "share",
                      "userModificationTime", "_isDeleted"
                    )
                    SELECT
                      "recordPrimaryKey", "recordType", "zoneName", "ownerName", "parentRecordPrimaryKey",
                      "parentRecordType", "lastKnownServerRecord", "_lastKnownServerRecordAllFields", "share",
                      "userModificationTime", "_isDeleted"
                    FROM "\(raw: previous)_metadata"
                    """
                )
                .execute(db)
                try #sql(#"DROP TABLE "\#(raw: previous)_metadata""#).execute(db)
            }
            migrator.register("Record Unconfirmed Changes") { db throws(ISO.`9075`.`3`.Error) in
                try #sql(#"DROP TABLE IF EXISTS "\#(raw: .sqliteCloudKitSchemaName)_pendingRecordZoneChanges""#).execute(db)
                try #sql(
                    """
                    CREATE TABLE IF NOT EXISTS "\(raw: .sqliteCloudKitSchemaName)_unconfirmedChanges" (
                      "recordName" TEXT NOT NULL,
                      "zoneName" TEXT NOT NULL,
                      "ownerName" TEXT NOT NULL,
                      "recordType" TEXT NOT NULL,
                      "isDeletion" INTEGER NOT NULL,
                      "revision" INTEGER NOT NULL,
                      PRIMARY KEY ("recordName", "zoneName", "ownerName")
                    ) STRICT
                    """
                )
                .execute(db)
                try recordUnconfirmedChanges(db)
            }
            migrator.register("Record Table Setups") { db throws(ISO.`9075`.`3`.Error) in
                try #sql(
                    """
                    CREATE TABLE IF NOT EXISTS "\(raw: .sqliteCloudKitSchemaName)_setups" (
                      "name" TEXT NOT NULL PRIMARY KEY,
                      "added" INTEGER NOT NULL,
                      "changed" TEXT NOT NULL,
                      "position" INTEGER NOT NULL
                    ) STRICT
                    """
                )
                .execute(db)
            }
            migrator.register("Keep Fetched Deletions") { db throws(ISO.`9075`.`3`.Error) in
                try #sql(
                    """
                    CREATE TABLE IF NOT EXISTS "\(raw: .sqliteCloudKitSchemaName)_unappliedDeletions" (
                      "recordName" TEXT NOT NULL,
                      "zoneName" TEXT NOT NULL,
                      "ownerName" TEXT NOT NULL,
                      "recordType" TEXT NOT NULL,
                      PRIMARY KEY ("recordName", "zoneName", "ownerName")
                    ) STRICT
                    """
                )
                .execute(db)
            }
            migrator.register("Keep Unread Assets") { db throws(ISO.`9075`.`3`.Error) in
                try #sql(
                    """
                    CREATE TABLE IF NOT EXISTS "\(raw: .sqliteCloudKitSchemaName)_unreadAssets" (
                      "record" TEXT NOT NULL,
                      "zone" TEXT NOT NULL,
                      "owner" TEXT NOT NULL,
                      "key" TEXT NOT NULL,
                      PRIMARY KEY ("record", "zone", "owner", "key")
                    ) STRICT
                    """
                )
                .execute(db)
            }
            migrator.register("Keep Field Times") { db throws(ISO.`9075`.`3`.Error) in
                try #sql(
                    """
                    CREATE TABLE IF NOT EXISTS "\(raw: .sqliteCloudKitSchemaName)_fieldTimes" (
                      "record" TEXT NOT NULL,
                      "key" TEXT NOT NULL,
                      "time" INTEGER NOT NULL,
                      PRIMARY KEY ("record", "key")
                    ) STRICT
                    """
                )
                .execute(db)
            }
            migrator.register("Keep Unsynced Records") { db throws(ISO.`9075`.`3`.Error) in
                let table = "\(String.sqliteCloudKitSchemaName)_unsyncedRecordIDs"
                for column in ["record", "assets"] {
                    guard try !exists(column: column, table: table, in: db) else { continue }
                    try #sql(
                        """
                        ALTER TABLE "\(raw: .sqliteCloudKitSchemaName)_unsyncedRecordIDs" ADD COLUMN "\(raw: column)" BLOB
                        """
                    )
                    .execute(db)
                }
            }
            try migrator.migrate(in: connection)
        }

        private func recordUnconfirmedChanges(_ db: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) {
            let metadata = "\(String.sqliteCloudKitSchemaName)_metadata"
            let changes = "\(String.sqliteCloudKitSchemaName)_unconfirmedChanges"
            try #sql(
                """
                INSERT OR IGNORE INTO \(quote: changes)
                SELECT "recordName", "zoneName", "ownerName", "recordType", "_isDeleted", 1
                FROM \(quote: metadata)
                WHERE "_isDeleted" OR "lastKnownServerRecord" IS NULL
                """
            )
            .execute(db)
            var last: Int64? = 0
            while let after = last {
                let page = try db.fetchAll(
                    """
                    SELECT "rowid", "lastKnownServerRecord" FROM \(quote: metadata)
                    WHERE "rowid" > \(.int(after)) AND "lastKnownServerRecord" IS NOT NULL AND NOT "_isDeleted"
                    ORDER BY "rowid" LIMIT 500
                    """
                ) { row throws(ISO.`9075`.`3`.Error) -> (id: Int64, isConfirmed: Bool) in
                    guard case .int(let id) = try row.value(at: 0), case .blob(let bytes) = try row.value(at: 1)
                    else { throw .decoding("a server record") }
                    return (id, CKRecord.isConfirmed(archive: bytes))
                }
                for row in page where !row.isConfirmed {
                    try #sql(
                        """
                        INSERT OR IGNORE INTO \(quote: changes)
                        SELECT "recordName", "zoneName", "ownerName", "recordType", 0, 1
                        FROM \(quote: metadata) WHERE "rowid" = \(bind: row.id)
                        """
                    )
                    .execute(db)
                }
                last = page.last?.id
            }
        }

        private func createMetadataTable(_ db: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) {
            try #sql(
                """
                CREATE TABLE "\(raw: .sqliteCloudKitSchemaName)_metadata" (
                  "recordPrimaryKey" TEXT NOT NULL,
                  "recordType" TEXT NOT NULL,
                  "recordName" TEXT NOT NULL AS ("recordPrimaryKey" || ':' || "recordType"),
                  "zoneName" TEXT NOT NULL,
                  "ownerName" TEXT NOT NULL,
                  "parentRecordPrimaryKey" TEXT,
                  "parentRecordType" TEXT,
                  "parentRecordName" TEXT AS ("parentRecordPrimaryKey" || ':' || "parentRecordType"),
                  "lastKnownServerRecord" BLOB,
                  "_lastKnownServerRecordAllFields" BLOB,
                  "share" BLOB,
                  "hasLastKnownServerRecord" INTEGER NOT NULL AS ("lastKnownServerRecord" IS NOT NULL),
                  "isShared" INTEGER NOT NULL AS ("share" IS NOT NULL),
                  "userModificationTime" INTEGER NOT NULL DEFAULT ("rulecodes_icloud_currentTime"()),
                  "_isDeleted" INTEGER NOT NULL DEFAULT 0,

                  PRIMARY KEY ("recordPrimaryKey", "recordType"),
                  UNIQUE ("recordName")
                ) STRICT
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE INDEX "\(raw: .sqliteCloudKitSchemaName)_metadata_zoneID"
                ON "\(raw: .sqliteCloudKitSchemaName)_metadata"("ownerName", "zoneName")
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE INDEX "\(raw: .sqliteCloudKitSchemaName)_metadata_parentRecordName"
                ON "\(raw: .sqliteCloudKitSchemaName)_metadata"("parentRecordName")
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE INDEX "\(raw: .sqliteCloudKitSchemaName)_metadata_isShared"
                ON "\(raw: .sqliteCloudKitSchemaName)_metadata"("isShared")
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE INDEX IF NOT EXISTS "\(raw: .sqliteCloudKitSchemaName)_metadata_hasLastKnownServerRecord"
                ON "\(raw: .sqliteCloudKitSchemaName)_metadata"("hasLastKnownServerRecord")
                """
            )
            .execute(db)
        }
    #endif

#endif
