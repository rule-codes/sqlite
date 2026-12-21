#if CloudKit && canImport(CloudKit)
    import CloudKit
    import Byte
    import Foundation
    import ISO_9075_Call_Level_Interface
    import Path
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import Time

    @Table("reminders") struct Reminder: Equatable, Identifiable {
        let id: Int
        var dueDate: Time.Instant?
        var isCompleted = false
        var priority: Int?
        var title = ""
        var remindersListID: Checklist.ID
    }
    @Table("remindersLists") struct Checklist: Equatable, Identifiable {
        let id: Int
        var title = ""
    }
    @Table("remindersListAssets") struct Cover: Equatable, Identifiable {
        @Column(primaryKey: true)
        var remindersListID: Checklist.ID
        var coverImage: [Byte]?
        var id: Checklist.ID { remindersListID }
    }
    @Table("remindersListPrivates") struct Pin: Equatable, Identifiable {
        @Column(primaryKey: true)
        var remindersListID: Checklist.ID
        var position = 0
        var id: Checklist.ID { remindersListID }
    }
    @Table("tags") struct Tag: Equatable, Identifiable {
        @Column(primaryKey: true)
        let title: String
        var id: String { title }
    }
    @Table("reminderTags") struct Tagging: Equatable, Identifiable {
        let id: Int
        var reminderID: Reminder.ID
        var tagID: Tag.ID
    }
    @Table("parents") struct Parent: Equatable, Identifiable {
        let id: Int
    }
    @Table("childWithOnDeleteSetNulls") struct Nulling: Equatable, Identifiable {
        let id: Int
        let parentID: Parent.ID?
    }
    @Table("childWithOnDeleteSetDefaults") struct Defaulting: Equatable, Identifiable {
        let id: Int
        let parentID: Parent.ID
    }
    @Table("localUsers") struct Member: Equatable, Identifiable {
        let id: Int
        var name = ""
        var parentID: Member.ID?
    }
    @Table("modelAs") struct Alpha: Equatable, Identifiable {
        let id: Int
        var count = 0
        @Column(generated: .virtual)
        let isEven: Bool
    }
    @Table("modelBs") struct Beta: Equatable, Identifiable {
        let id: Int
        var isOn = false
        var modelAID: Alpha.ID
    }
    @Table("modelCs") struct Gamma: Equatable, Identifiable {
        let id: Int
        var title = ""
        var modelBID: Beta.ID
    }
    @Table("unsyncedModels") struct Unsynced: Equatable, Identifiable {
        let id: Int
    }
    @Table("scopedModels") struct Sliced: Equatable, Identifiable {
        let id: Int
        var title = ""
        var isDeleted = false
    }
    extension Sliced {
        static let all = Self.where { !$0.isDeleted }
    }

    func cloudKitTestDatabase(
        containerIdentifier: String,
        attachMetadatabase: Bool
            // swift-linter:disable:next untyped throws
            // REASON: Test setup and helpers run user-supplied closures and drivers that throw several error types, so no single typed error fits.
    ) async throws -> SQLite.Database {
        var configuration = SQLite.Configuration()
        configuration.prepare { (db: borrowing SQLite.Connection) throws(ISO.`9075`.Error) in
            if attachMetadatabase {
                try db.attach(metadatabaseOf: containerIdentifier)
            }
        }
        let url = URL.temporaryDirectory.appending(
            path: "\(ProcessInfo.processInfo.globallyUniqueString).sqlite"
        )
        let database = try SQLite.Database(path: try Path::Path(validating: url.path()), configuration: configuration)
        try await database.write { db in
            try #sql(
                """
                CREATE TABLE "remindersLists" (
                  "id" INT PRIMARY KEY NOT NULL,
                  "title" TEXT NOT NULL ON CONFLICT REPLACE DEFAULT ''
                ) STRICT
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE TABLE "remindersListAssets" (
                  "remindersListID" INTEGER NOT NULL PRIMARY KEY
                    REFERENCES "remindersLists"("id") ON DELETE CASCADE,
                  "coverImage" BLOB NOT NULL
                ) STRICT
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE TABLE "remindersListPrivates" (
                  "remindersListID" INTEGER PRIMARY KEY NOT NULL REFERENCES "remindersLists"("id")
                    ON DELETE CASCADE,
                  "position" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 0
                ) STRICT
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE TABLE "reminders" (
                  "id" INT PRIMARY KEY NOT NULL,
                  "dueDate" TEXT,
                  "isCompleted" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 0,
                  "priority" INTEGER,
                  "title" TEXT NOT NULL ON CONFLICT REPLACE DEFAULT '',
                  "remindersListID" INTEGER NOT NULL,

                  FOREIGN KEY("remindersListID") REFERENCES "remindersLists"("id") ON DELETE CASCADE ON UPDATE CASCADE
                ) STRICT
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE TABLE "tags" (
                  "title" TEXT PRIMARY KEY NOT NULL COLLATE NOCASE
                ) STRICT
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE TABLE "reminderTags" (
                  "id" INT PRIMARY KEY NOT NULL,
                  "reminderID" INTEGER NOT NULL REFERENCES "reminders"("id") ON DELETE CASCADE,
                  "tagID" TEXT NOT NULL REFERENCES "tags"("title") ON DELETE CASCADE ON UPDATE CASCADE
                ) STRICT
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE TABLE "parents"(
                  "id" INT PRIMARY KEY NOT NULL
                ) STRICT
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE TABLE "childWithOnDeleteSetNulls"(
                  "id" INT PRIMARY KEY NOT NULL,
                  "parentID" INTEGER REFERENCES "parents"("id") ON DELETE SET NULL ON UPDATE SET NULL
                ) STRICT
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE TABLE "childWithOnDeleteSetDefaults"(
                  "id" INT PRIMARY KEY NOT NULL,
                  "parentID" INTEGER NOT NULL DEFAULT 0
                    REFERENCES "parents"("id") ON DELETE SET DEFAULT ON UPDATE SET DEFAULT
                ) STRICT
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE TABLE "localUsers" (
                  "id" INT PRIMARY KEY NOT NULL,
                  "name" TEXT NOT NULL ON CONFLICT REPLACE DEFAULT '',
                  "parentID" INTEGER REFERENCES "localUsers"("id") ON DELETE CASCADE
                ) STRICT
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE TABLE "modelAs" (
                  "id" INT PRIMARY KEY NOT NULL,
                  "count" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 0,
                  "isEven" INTEGER GENERATED ALWAYS AS ("count" % 2 == 0) VIRTUAL
                )
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE TABLE "modelBs" (
                  "id" INT PRIMARY KEY NOT NULL,
                  "isOn" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 0,
                  "modelAID" INTEGER NOT NULL REFERENCES "modelAs"("id") ON DELETE CASCADE
                )
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE TABLE "modelCs" (
                  "id" INT PRIMARY KEY NOT NULL,
                  "title" TEXT NOT NULL ON CONFLICT REPLACE DEFAULT '',
                  "modelBID" INTEGER NOT NULL REFERENCES "modelBs"("id") ON DELETE CASCADE
                )
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE TABLE "unsyncedModels" (
                  "id" INT PRIMARY KEY NOT NULL
                )
                """
            )
            .execute(db)
            try #sql(
                """
                CREATE TABLE "scopedModels" (
                  "id" INT PRIMARY KEY NOT NULL,
                  "title" TEXT NOT NULL ON CONFLICT REPLACE DEFAULT '',
                  "isDeleted" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 0
                ) STRICT
                """
            )
            .execute(db)
        }
        return database
    }
#endif
