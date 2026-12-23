#if CloudKit && canImport(CloudKit)
    import CloudKit
    import Foundation
    import OSLog
    import Path
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    @testable import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import Testing
    import Time

    @Suite(.timeLimit(.minutes(5))) struct `Metadatabase Tests` {
        @Test func `an in-memory database gets a metadatabase of its own in a temporary file`() async throws {
            let url = try URL.metadatabase(databasePath: ":memory:", containerIdentifier: nil)
            let other = try URL.metadatabase(databasePath: ":memory:", containerIdentifier: nil)
            #expect(!url.isInMemory)
            #expect(url != other)

            let metadatabase = try defaultMetadatabase(
                logger: Logger(subsystem: "test", category: "test"),
                url: url,
                context: .test
            )
            let mainDatabaseFile = try await metadatabase.read { db in
                try SQLite.Pragma.Database.List.where { $0.name.eq("main") }.select(\.file).fetch.one(db)
            }
            #expect(mainDatabaseFile?.hasSuffix(url.lastPathComponent) == true)
        }

        @Test func `a metadatabase under the earlier names keeps its rows under the new names`() async throws {
            let url = try URL.metadatabase(databasePath: ":memory:", containerIdentifier: nil)
            let metadatabase = try defaultMetadatabase(
                logger: Logger(subsystem: "test", category: "test"),
                url: url,
                context: .test
            )
            try await metadatabase.write { db in
                try db.execute(
                    script: """
                        CREATE TABLE grdb_migrations (identifier TEXT NOT NULL PRIMARY KEY);
                        CREATE TABLE "swiftsqlite_icloud_metadata" (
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
                          "userModificationTime" INTEGER NOT NULL DEFAULT ("swiftsqlite_icloud_currentTime"()),
                          "_isDeleted" INTEGER NOT NULL DEFAULT 0,

                          PRIMARY KEY ("recordPrimaryKey", "recordType"),
                          UNIQUE ("recordName")
                        ) STRICT;
                        CREATE INDEX "swiftsqlite_icloud_metadata_zoneID"
                        ON "swiftsqlite_icloud_metadata"("ownerName", "zoneName");
                        CREATE INDEX "swiftsqlite_icloud_metadata_parentRecordName"
                        ON "swiftsqlite_icloud_metadata"("parentRecordName");
                        CREATE INDEX "swiftsqlite_icloud_metadata_isShared"
                        ON "swiftsqlite_icloud_metadata"("isShared");
                        CREATE INDEX "swiftsqlite_icloud_metadata_hasLastKnownServerRecord"
                        ON "swiftsqlite_icloud_metadata"("hasLastKnownServerRecord");
                        CREATE TABLE "swiftsqlite_icloud_recordTypes" (
                          "tableName" TEXT NOT NULL PRIMARY KEY,
                          "schema" TEXT NOT NULL,
                          "tableInfo" TEXT NOT NULL
                        ) STRICT;
                        CREATE TABLE "swiftsqlite_icloud_stateSerialization" (
                          "scope" TEXT NOT NULL PRIMARY KEY,
                          "data" TEXT NOT NULL
                        ) STRICT;
                        CREATE TABLE "swiftsqlite_icloud_unsyncedRecordIDs" (
                          "recordName" TEXT NOT NULL,
                          "zoneName" TEXT NOT NULL,
                          "ownerName" TEXT NOT NULL,
                          PRIMARY KEY ("recordName", "zoneName", "ownerName")
                        ) STRICT;
                        CREATE TABLE "swiftsqlite_icloud_pendingRecordZoneChanges" (
                          "pendingRecordZoneChange" BLOB NOT NULL
                        ) STRICT;
                        INSERT INTO grdb_migrations VALUES ('Create Metadata Tables');
                        INSERT INTO "swiftsqlite_icloud_metadata"
                          ("recordPrimaryKey", "recordType", "zoneName", "ownerName", "lastKnownServerRecord", "userModificationTime")
                        VALUES ('1', 'reminders', 'zone', 'owner', x'0102', 7), ('2', 'reminders', 'zone', 'owner', NULL, 8);
                        INSERT INTO "swiftsqlite_icloud_stateSerialization" VALUES ('private', '{}');
                        INSERT INTO "swiftsqlite_icloud_recordTypes" VALUES ('reminders', 'CREATE TABLE reminders (id)', '[]');
                        """
                )
                try prepare(metadatabase: db)
            }
            let found = try await metadatabase.read { db in
                let value0: String? = try #sql(#"SELECT count(*) FROM sqlite_master WHERE name LIKE '%swiftsqlite%' OR sql LIKE '%swiftsqlite%'"#, as: Int.self).fetch.one(db).map { "\($0)" }
                let value1: String? = try #sql(#"SELECT count(*) FROM "rulecodes_icloud_metadata" WHERE "hasLastKnownServerRecord""#, as: Int.self).fetch.one(db).map { "\($0)" }
                let value2: String? = try #sql(#"SELECT sum("userModificationTime") FROM "rulecodes_icloud_metadata""#, as: Int.self).fetch.one(db).map { "\($0)" }
                let value3: String? = try #sql(#"SELECT count(*) FROM "rulecodes_icloud_stateSerialization""#, as: Int.self).fetch.one(db).map { "\($0)" }
                let value4: String? = try #sql(#"SELECT count(*) FROM "rulecodes_icloud_recordTypes""#, as: Int.self).fetch.one(db).map { "\($0)" }
                let value5: String? = try #sql(#"SELECT count(*) FROM sqlite_master WHERE type = 'index' AND name LIKE 'rulecodes_icloud_metadata_%'"#, as: Int.self).fetch.one(db).map { "\($0)" }
                return [value0, value1, value2, value3, value4, value5]
            }
            #expect(found == ["0", "1", "15", "1", "1", "4"])
        }

        @Test func `records iCloud never confirmed become unconfirmed changes`() async throws {
            let url = try URL.metadatabase(databasePath: ":memory:", containerIdentifier: nil)
            let metadatabase = try defaultMetadatabase(
                logger: Logger(subsystem: "test", category: "test"),
                url: url,
                context: .test
            )
            @Sendable func record(_ name: String, tag: Int?) -> CKRecord {
                let record = CKRecord(recordType: "reminders", recordID: CKRecord.ID(recordName: name))
                record._recordChangeTag = tag
                return record
            }
            let changes = try await metadatabase.write { db in
                try prepare(metadatabase: db)
                try #sql(#"DROP TABLE "rulecodes_icloud_unconfirmedChanges""#).execute(db)
                try #sql(#"CREATE TABLE "rulecodes_icloud_pendingRecordZoneChanges" ("pendingRecordZoneChange" BLOB NOT NULL) STRICT"#).execute(db)
                try #sql(#"DELETE FROM "_sql_migrations" WHERE "name" = 'Record Unconfirmed Changes'"#).execute(db)
                for (key, record) in [
                    ("confirmed", record("confirmed:reminders", tag: 1)), ("sent", record("sent:reminders", tag: nil)),
                    ("new", nil), ("deleted", record("deleted:reminders", tag: 1)),
                ] {
                    try SQLite.Sync.Metadata.insert {
                        SQLite.Sync.Metadata(
                            recordPrimaryKey: key,
                            recordType: "reminders",
                            zoneName: "zone",
                            ownerName: "owner",
                            lastKnownServerRecord: record,
                            userModificationTime: Time.Instant(secondsSinceUnixEpoch: 0)
                        )
                    }
                    .execute(db)
                }
                try #sql(#"UPDATE "rulecodes_icloud_metadata" SET "_isDeleted" = 1 WHERE "recordPrimaryKey" = 'deleted'"#).execute(db)
                try prepare(metadatabase: db)
                return try SQLite.Sync.Change.all.order(by: \.recordName).fetch.all(db)
            }
            #expect(changes.map(\.recordName) == ["deleted:reminders", "new:reminders", "sent:reminders"])
            #expect(changes.map(\.isDeletion) == [true, false, false])
        }

        @Test func `a modification time is stored as nanoseconds since 1970 and read back as the same instant`() async throws {
            let url = try URL.metadatabase(databasePath: ":memory:", containerIdentifier: nil)
            let metadatabase = try defaultMetadatabase(
                logger: Logger(subsystem: "test", category: "test"),
                url: url,
                context: .test
            )
            let modified = try Time.Instant(secondsSinceUnixEpoch: 1_798_011_762, nanosecondFraction: 123_456_789)
            let (stored, read) = try await metadatabase.write { db in
                try prepare(metadatabase: db)
                try SQLite.Sync.Metadata.insert {
                    SQLite.Sync.Metadata(
                        recordPrimaryKey: "1",
                        recordType: "reminders",
                        zoneName: "zone",
                        ownerName: "owner",
                        userModificationTime: modified
                    )
                }
                .execute(db)
                return (
                    try #sql(#"SELECT "userModificationTime" FROM "rulecodes_icloud_metadata""#, as: Int.self).fetch.one(db),
                    try SQLite.Sync.Metadata.select(\.userModificationTime).fetch.one(db)
                )
            }
            #expect(stored == 1_798_011_762_123_456_789)
            #expect(read == modified)
        }

        @Test func `a metadatabase made by GRDB is taken over as it is`() async throws {
            let url = try URL.metadatabase(databasePath: ":memory:", containerIdentifier: nil)
            let metadatabase = try defaultMetadatabase(
                logger: Logger(subsystem: "test", category: "test"),
                url: url,
                context: .test
            )
            try await metadatabase.write { db in
                try prepare(metadatabase: db)
                try #sql(
                    """
                    INSERT INTO "rulecodes_icloud_metadata"
                      ("recordPrimaryKey", "recordType", "zoneName", "ownerName", "userModificationTime")
                    VALUES ('1', 'reminders', 'zone', 'owner', 0)
                    """
                )
                .execute(db)
                try #sql(#"CREATE TABLE "grdb_migrations" ("identifier" TEXT NOT NULL PRIMARY KEY)"#).execute(db)
                try #sql(#"INSERT INTO "grdb_migrations" VALUES ('Create Metadata Tables')"#).execute(db)
                try #sql(#"DROP TABLE "_sql_migrations""#).execute(db)
            }

            let counts = try await metadatabase.write { db in
                try prepare(metadatabase: db)
                return [
                    try #sql(#"SELECT count(*) FROM "rulecodes_icloud_metadata""#, as: Int.self).fetch.one(db),
                    try #sql(#"SELECT count(*) FROM "grdb_migrations""#, as: Int.self).fetch.one(db),
                    try #sql(#"SELECT count(*) FROM "_sql_migrations""#, as: Int.self).fetch.one(db),
                ]
            }
            #expect(counts[0] == 1)
            #expect(counts[1] == 1)
            #expect(counts[2] == 6)
        }

        @Test func `a metadatabase made by upstream SQLiteData under other table names gets its own tables`() async throws {
            let url = try URL.metadatabase(databasePath: ":memory:", containerIdentifier: nil)
            let metadatabase = try defaultMetadatabase(
                logger: Logger(subsystem: "test", category: "test"),
                url: url,
                context: .test
            )
            let counts = try await metadatabase.write { db in
                try db.execute(
                    script: """
                        CREATE TABLE grdb_migrations (identifier TEXT NOT NULL PRIMARY KEY);
                        INSERT INTO grdb_migrations VALUES ('Create Metadata Tables');
                        CREATE TABLE "sqlitedata_icloud_metadata" ("recordPrimaryKey" TEXT NOT NULL);
                        """
                )
                try prepare(metadatabase: db)
                return [
                    try #sql(#"SELECT count(*) FROM sqlite_master WHERE name = 'rulecodes_icloud_metadata'"#, as: Int.self).fetch.one(db),
                    try #sql(#"SELECT count(*) FROM sqlite_master WHERE name = 'rulecodes_icloud_stateSerialization'"#, as: Int.self).fetch.one(db),
                    try #sql(#"SELECT count(*) FROM "_sql_migrations""#, as: Int.self).fetch.one(db),
                ]
            }
            #expect(counts == [1, 1, 6])
        }
    }
#endif
