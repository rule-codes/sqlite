#if SQL
    import IETF_RFC_9562
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQL_Test
    import SQLite
    import SQLite_Rebuild
    import SQLite_Rekeying
    import SQLite_SQL
    import SQLite_Test
    import SQLite_Test_Support
    import Snapshot
    import Synchronization
    import Test_Runner_Inline_Snapshot
    import Testing

    @Suite struct `SQLite.Rekeying Tests` {
        @Table("parents") struct Parent: Identifiable {
            let id: IETF.RFC.`9562`.UUID
            var title = ""
        }
        @Table("children") struct Child {
            let id: IETF.RFC.`9562`.UUID
            var title = ""
            var parentID: Parent.ID
        }
        @Table("tags") struct Tag {
            let id: IETF.RFC.`9562`.UUID
            var title = ""
        }
        @Table("phoneNumbers") struct Phone {
            @Column(primaryKey: true)
            let number: String
        }
        @Table("users") struct User {
            @Column(primaryKey: true)
            let identifier: IETF.RFC.`9562`.UUID
            var name = ""
        }
        @Table("counters") struct Counter {
            let id: Int
            var title = ""
        }
        let database: SQLite.Database
        let incrementingUUID = Incrementing()

        init() async throws {
            database = try SQLite.Database()
            try await database.write(transaction: .omitted) { db in
                db.add(function: $uuid)
                db.add(function: $customUUID)
            }
        }

        @DatabaseFunction
        func uuid() -> IETF.RFC.`9562`.UUID {
            incrementingUUID()
        }

        @DatabaseFunction
        func customUUID() -> IETF.RFC.`9562`.UUID {
            incrementingUUID()
        }

        @Test func `migrates integer primary keys, foreign keys and missing primary keys to UUIDs`() async throws {
            try await database.write { db in
                try #sql(
                    """
                    CREATE TABLE "parents" (
                      "id" INTEGER PRIMARY KEY AUTOINCREMENT,
                      "title" TEXT NOT NULL
                    ) STRICT
                    """
                )
                .execute(db)
                try #sql(
                    """
                    CREATE TABLE "children" (
                      "id" INTEGER PRIMARY KEY AUTOINCREMENT,
                      "title" TEXT NOT NULL,
                      "parentID" INTEGER NOT NULL REFERENCES "parents"("id") ON DELETE CASCADE
                    ) STRICT
                    """
                )
                .execute(db)
                try #sql(
                    """
                    CREATE TABLE "tags" (
                      "title" TEXT NOT NULL
                    ) STRICT
                    """
                )
                .execute(db)
                try seed(db)
            }

            try await migrate()

            await snapshot(as: .rows(in: database)) {
                objects
            } matches: {
                #"""
                ┌─────────┬────────────┬────────────┬──────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
                │ "table" │ "children" │ "children" │ "CREATE TABLE \"children\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  \"title\" TEXT NOT NULL,\n  \"parentID\" TEXT NOT NULL REFERENCES \"parents\"(\"id\") ON DELETE CASCADE\n) STRICT" │
                │ "table" │ "parents"  │ "parents"  │ "CREATE TABLE \"parents\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  \"title\" TEXT NOT NULL\n) STRICT"                                                                                  │
                │ "table" │ "tags"     │ "tags"     │ "CREATE TABLE \"tags\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  \"title\" TEXT NOT NULL\n) STRICT"                                                                                     │
                └─────────┴────────────┴────────────┴──────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
                """#
            }
            await snapshot(as: .rows(in: database)) {
                Parent.all
            } matches: {
                """
                ┌─────────────────────────────────────────────┐
                │ Parent(                                     │
                │   id: e3f34557-843a-17cc-eefc-5287c1748c09, │
                │   title: "foo"                              │
                │ )                                           │
                ├─────────────────────────────────────────────┤
                │ Parent(                                     │
                │   id: c7124241-65eb-5fe6-6ff9-f0c635774c58, │
                │   title: "bar"                              │
                │ )                                           │
                ├─────────────────────────────────────────────┤
                │ Parent(                                     │
                │   id: a68a6896-42fb-a9b3-faa6-7a3eade7a3a6, │
                │   title: "baz"                              │
                │ )                                           │
                └─────────────────────────────────────────────┘
                """
            }
            await snapshot(as: .rows(in: database)) {
                Child.all
            } matches: {
                """
                ┌──────────────────────────────────────────────────┐
                │ Child(                                           │
                │   id: 1f25bedb-f6c8-ab65-b903-abd88666532f,      │
                │   title: "foo",                                  │
                │   parentID: e3f34557-843a-17cc-eefc-5287c1748c09 │
                │ )                                                │
                ├──────────────────────────────────────────────────┤
                │ Child(                                           │
                │   id: d3d40da9-333a-336f-ed13-df6610efe414,      │
                │   title: "bar",                                  │
                │   parentID: c7124241-65eb-5fe6-6ff9-f0c635774c58 │
                │ )                                                │
                ├──────────────────────────────────────────────────┤
                │ Child(                                           │
                │   id: f7343f46-fccf-a95e-5bd4-df2700e0e2c2,      │
                │   title: "baz",                                  │
                │   parentID: a68a6896-42fb-a9b3-faa6-7a3eade7a3a6 │
                │ )                                                │
                └──────────────────────────────────────────────────┘
                """
            }
            await snapshot(as: .rows(in: database)) {
                Tag.all
            } matches: {
                """
                ┌─────────────────────────────────────────────┐
                │ Tag(                                        │
                │   id: 00000000-0000-0000-0000-000000000001, │
                │   title: "personal"                         │
                │ )                                           │
                ├─────────────────────────────────────────────┤
                │ Tag(                                        │
                │   id: 00000000-0000-0000-0000-000000000002, │
                │   title: "business"                         │
                │ )                                           │
                └─────────────────────────────────────────────┘
                """
            }
        }

        @Test func `preserves the rowid`() async throws {
            try await database.write { db in
                try #sql(
                    """
                    CREATE TABLE "parents" (
                      "id" INTEGER PRIMARY KEY AUTOINCREMENT,
                      "title" TEXT NOT NULL
                    ) STRICT
                    """
                )
                .execute(db)
                try #sql(
                    """
                    INSERT INTO "parents" ("id", "title") VALUES (1, 'blob'), (1000, 'blob jr')
                    """
                )
                .execute(db)
            }

            try await migrate(tables: Parent.self)

            await snapshot(as: .rows(in: database)) {
                Parent.select { ($0.rowid, $0) }
            } matches: {
                """
                ┌──────┬─────────────────────────────────────────────┐
                │ 1    │ Parent(                                     │
                │      │   id: e3f34557-843a-17cc-eefc-5287c1748c09, │
                │      │   title: "blob"                             │
                │      │ )                                           │
                ├──────┼─────────────────────────────────────────────┤
                │ 1000 │ Parent(                                     │
                │      │   id: d8795de0-1302-4756-1857-b50c81d9c7c0, │
                │      │   title: "blob jr"                          │
                │      │ )                                           │
                └──────┴─────────────────────────────────────────────┘
                """
            }
        }

        @Test func `rejects a primary key that is already a UUID`() async throws {
            try await database.write { db in
                try #sql(
                    """
                    CREATE TABLE "parents" (
                      "id" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (uuid()),
                      "title" TEXT NOT NULL
                    ) STRICT
                    """
                )
                .execute(db)
            }

            let error = await #expect(throws: (any Swift.Error).self) {
                try await migrate(tables: Parent.self)
            }
            #expect(error.map(describe) == "Invalid primary key. The table must have either no primary key or a single integer primary key to migrate.")

            await snapshot(as: .rows(in: database)) {
                objects
            } matches: {
                #"""
                ┌─────────┬───────────┬───────────┬─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
                │ "table" │ "parents" │ "parents" │ "CREATE TABLE \"parents\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (uuid()),\n  \"title\" TEXT NOT NULL\n) STRICT" │
                └─────────┴───────────┴───────────┴─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
                """#
            }
        }

        @Test func `drops unique constraints`() async throws {
            try await database.write { db in
                try #sql(
                    """
                    CREATE TABLE "users" (
                      "id" INTEGER,
                      "title" TEXT NOT NULL,

                      PRIMARY KEY("id"),
                      UNIQUE("title") ON CONFLICT REPLACE
                    ) STRICT
                    """
                )
                .execute(db)
                try #sql(
                    """
                    CREATE TABLE "tags" (
                      "title" TEXT NOT NULL UNIQUE,
                      "name" TEXT NOT NULL UNIQUE ON CONFLICT IGNORE
                    ) STRICT
                    """
                )
                .execute(db)
            }

            try await database.write(transaction: .omitted) { db in
                try #sql("PRAGMA foreign_keys = OFF").execute(db)
                try db.transaction {
                    try SQLite.Rekeying.run(
                        db,
                        primaryKeys: User.self,
                        Tag.self,
                        uniqueness: .dropped,
                        uuid: $uuid
                    )
                    return .commit
                }
                try #sql("PRAGMA foreign_keys = ON").execute(db)
            }

            await snapshot(as: .rows(in: database)) {
                objects
            } matches: {
                #"""
                ┌─────────┬─────────┬─────────┬─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
                │ "table" │ "tags"  │ "tags"  │ "CREATE TABLE \"tags\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  \"title\" TEXT NOT NULL,\n  \"name\" TEXT NOT NULL\n) STRICT" │
                │ "table" │ "users" │ "users" │ "CREATE TABLE \"users\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  \"title\" TEXT NOT NULL) STRICT"                             │
                └─────────┴─────────┴─────────┴─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
                """#
            }
        }

        @Table("users") struct Unique {
            @Column(primaryKey: true)
            let unique: IETF.RFC.`9562`.UUID
            var title = ""
        }
        @Test func `migrates a primary key named unique`() async throws {
            try await database.write { db in
                try #sql(
                    """
                    CREATE TABLE "users" (
                      "unique" INTEGER,
                      "title" TEXT NOT NULL,
                      PRIMARY KEY("unique")
                    ) STRICT
                    """
                )
                .execute(db)
            }

            try await database.write(transaction: .omitted) { db in
                try #sql("PRAGMA foreign_keys = OFF").execute(db)
                try db.transaction {
                    try SQLite.Rekeying.run(
                        db,
                        primaryKeys: Unique.self,
                        uniqueness: .dropped,
                        uuid: $uuid
                    )
                    return .commit
                }
                try #sql("PRAGMA foreign_keys = ON").execute(db)
            }

            await snapshot(as: .rows(in: database)) {
                objects
            } matches: {
                #"""
                ┌─────────┬─────────┬─────────┬─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
                │ "table" │ "users" │ "users" │ "CREATE TABLE \"users\" (\n  \"unique\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  \"title\" TEXT NOT NULL) STRICT" │
                └─────────┴─────────┴─────────┴─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
                """#
            }
        }

        @Test func `preserves column constraints`() async throws {
            try await database.write { db in
                try #sql(
                    """
                    CREATE TABLE "parents" (
                      "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT UNIQUE CHECK("id" > 0),
                      "title" TEXT NOT NULL CHECK(length("title") > 0)
                    ) STRICT
                    """
                )
                .execute(db)
                try #sql(
                    """
                    CREATE TABLE "children" (
                      "id" INTEGER PRIMARY KEY, -- No autoincrement
                      "title" TEXT COLLATE NOCASE NOT NULL DEFAULT (''),
                      "parentID" INTEGER NOT NULL REFERENCES "parents"("id") ON DELETE CASCADE,
                      "exclaimedTitle" TEXT NOT NULL AS ("title" || '!') STORED
                    ) STRICT
                    """
                )
                .execute(db)
                try #sql(
                    """
                    CREATE TABLE "tags" (
                      "title" TEXT NOT NULL UNIQUE
                    ) STRICT
                    """
                )
                .execute(db)
                try seed(db)
            }

            try await migrate()

            await snapshot(as: .rows(in: database)) {
                objects
            } matches: {
                #"""
                ┌─────────┬────────────┬────────────┬────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
                │ "table" │ "children" │ "children" │ "CREATE TABLE \"children\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()), -- No autoincrement\n  \"title\" TEXT COLLATE NOCASE NOT NULL DEFAULT (\'\'),\n  \"parentID\" TEXT NOT NULL REFERENCES \"parents\"(\"id\") ON DELETE CASCADE,\n  \"exclaimedTitle\" TEXT NOT NULL AS (\"title\" || \'!\') STORED\n) STRICT" │
                │ "table" │ "parents"  │ "parents"  │ "CREATE TABLE \"parents\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  \"title\" TEXT NOT NULL CHECK(length(\"title\") > 0)\n) STRICT"                                                                                                                                                                           │
                │ "table" │ "tags"     │ "tags"     │ "CREATE TABLE \"tags\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  \"title\" TEXT NOT NULL UNIQUE\n) STRICT"                                                                                                                                                                                                    │
                └─────────┴────────────┴────────────┴────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
                """#
            }
            await snapshot(as: .rows(in: database)) {
                Parent.all
            } matches: {
                """
                ┌─────────────────────────────────────────────┐
                │ Parent(                                     │
                │   id: e3f34557-843a-17cc-eefc-5287c1748c09, │
                │   title: "foo"                              │
                │ )                                           │
                ├─────────────────────────────────────────────┤
                │ Parent(                                     │
                │   id: c7124241-65eb-5fe6-6ff9-f0c635774c58, │
                │   title: "bar"                              │
                │ )                                           │
                ├─────────────────────────────────────────────┤
                │ Parent(                                     │
                │   id: a68a6896-42fb-a9b3-faa6-7a3eade7a3a6, │
                │   title: "baz"                              │
                │ )                                           │
                └─────────────────────────────────────────────┘
                """
            }
            await snapshot(as: .rows(in: database)) {
                Child.all
            } matches: {
                """
                ┌──────────────────────────────────────────────────┐
                │ Child(                                           │
                │   id: 1f25bedb-f6c8-ab65-b903-abd88666532f,      │
                │   title: "foo",                                  │
                │   parentID: e3f34557-843a-17cc-eefc-5287c1748c09 │
                │ )                                                │
                ├──────────────────────────────────────────────────┤
                │ Child(                                           │
                │   id: d3d40da9-333a-336f-ed13-df6610efe414,      │
                │   title: "bar",                                  │
                │   parentID: c7124241-65eb-5fe6-6ff9-f0c635774c58 │
                │ )                                                │
                ├──────────────────────────────────────────────────┤
                │ Child(                                           │
                │   id: f7343f46-fccf-a95e-5bd4-df2700e0e2c2,      │
                │   title: "baz",                                  │
                │   parentID: a68a6896-42fb-a9b3-faa6-7a3eade7a3a6 │
                │ )                                                │
                └──────────────────────────────────────────────────┘
                """
            }
            await snapshot(as: .rows(in: database)) {
                Tag.select(\.title)
            } matches: {
                """
                ┌────────────┐
                │ "business" │
                │ "personal" │
                └────────────┘
                """
            }
        }

        @Test func `preserves top-level constraints`() async throws {
            try await database.write { db in
                try #sql(
                    """
                    CREATE TABLE "parents" (
                      "id" INTEGER,
                      "title" TEXT NOT NULL,

                      PRIMARY KEY("id"),
                      UNIQUE("title")
                    ) STRICT
                    """
                )
                .execute(db)
                try #sql(
                    """
                    CREATE TABLE "children" (
                      "id" INTEGER PRIMARY KEY AUTOINCREMENT,
                      "title" TEXT NOT NULL,
                      "parentID" INTEGER NOT NULL,

                      CHECK("id" > 0 AND length("title") > 0),
                      FOREIGN KEY ("parentID") REFERENCES "parents"("id") ON DELETE CASCADE
                    ) STRICT
                    """
                )
                .execute(db)
                try #sql(
                    """
                    CREATE TABLE "tags" (
                      "title" TEXT NOT NULL
                    ) STRICT
                    """
                )
                .execute(db)
                try seed(db)
            }

            try await migrate()

            await snapshot(as: .rows(in: database)) {
                objects
            } matches: {
                #"""
                ┌─────────┬────────────┬────────────┬───────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
                │ "table" │ "children" │ "children" │ "CREATE TABLE \"children\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  \"title\" TEXT NOT NULL,\n  \"parentID\" TEXT NOT NULL,\n\n  CHECK(\"id\" > 0 AND length(\"title\") > 0),\n  FOREIGN KEY (\"parentID\") REFERENCES \"parents\"(\"id\") ON DELETE CASCADE\n) STRICT" │
                │ "table" │ "parents"  │ "parents"  │ "CREATE TABLE \"parents\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  \"title\" TEXT NOT NULL,\n  UNIQUE(\"title\")\n) STRICT"                                                                                                                                             │
                │ "table" │ "tags"     │ "tags"     │ "CREATE TABLE \"tags\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  \"title\" TEXT NOT NULL\n) STRICT"                                                                                                                                                                      │
                └─────────┴────────────┴────────────┴───────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
                """#
            }
            await snapshot(as: .rows(in: database)) {
                Parent.all
            } matches: {
                """
                ┌─────────────────────────────────────────────┐
                │ Parent(                                     │
                │   id: e3f34557-843a-17cc-eefc-5287c1748c09, │
                │   title: "foo"                              │
                │ )                                           │
                ├─────────────────────────────────────────────┤
                │ Parent(                                     │
                │   id: c7124241-65eb-5fe6-6ff9-f0c635774c58, │
                │   title: "bar"                              │
                │ )                                           │
                ├─────────────────────────────────────────────┤
                │ Parent(                                     │
                │   id: a68a6896-42fb-a9b3-faa6-7a3eade7a3a6, │
                │   title: "baz"                              │
                │ )                                           │
                └─────────────────────────────────────────────┘
                """
            }
            await snapshot(as: .rows(in: database)) {
                Child.all
            } matches: {
                """
                ┌──────────────────────────────────────────────────┐
                │ Child(                                           │
                │   id: 1f25bedb-f6c8-ab65-b903-abd88666532f,      │
                │   title: "foo",                                  │
                │   parentID: e3f34557-843a-17cc-eefc-5287c1748c09 │
                │ )                                                │
                ├──────────────────────────────────────────────────┤
                │ Child(                                           │
                │   id: d3d40da9-333a-336f-ed13-df6610efe414,      │
                │   title: "bar",                                  │
                │   parentID: c7124241-65eb-5fe6-6ff9-f0c635774c58 │
                │ )                                                │
                ├──────────────────────────────────────────────────┤
                │ Child(                                           │
                │   id: f7343f46-fccf-a95e-5bd4-df2700e0e2c2,      │
                │   title: "baz",                                  │
                │   parentID: a68a6896-42fb-a9b3-faa6-7a3eade7a3a6 │
                │ )                                                │
                └──────────────────────────────────────────────────┘
                """
            }
            await snapshot(as: .rows(in: database)) {
                Tag.select(\.title)
            } matches: {
                """
                ┌────────────┐
                │ "personal" │
                │ "business" │
                └────────────┘
                """
            }
        }

        @Test func `preserves comments and newlines`() async throws {
            try await database.write { db in
                try #sql(
                    """
                    -- Comment
                    CREATE TABLE "parents" ( -- Comment
                      -- Comment
                      "id" INTEGER -- Comment
                        -- Comment
                        PRIMARY KEY -- Comment
                        -- Comment
                        AUTOINCREMENT, -- Comment
                      -- Comment
                      "title" TEXT NOT NULL -- Comment
                      -- Comment
                    ) STRICT -- Comment
                    -- Comment
                    """
                )
                .execute(db)
                try #sql(
                    """
                    CREATE TABLE "children" (
                      "id" INTEGER PRIMARY KEY AUTOINCREMENT,
                      "title" TEXT NOT NULL,
                      "parentID" INTEGER
                        NOT NULL
                        REFERENCES "parents"("id")
                        ON DELETE CASCADE
                        ON UPDATE CASCADE
                    ) STRICT
                    """
                )
                .execute(db)
                try #sql(
                    """
                    CREATE TABLE "tags" (
                      "title" TEXT NOT NULL
                    ) STRICT
                    """
                )
                .execute(db)
                try seed(db)
            }

            try await migrate()

            await snapshot(as: .rows(in: database)) {
                objects
            } matches: {
                #"""
                ┌─────────┬────────────┬────────────┬────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
                │ "table" │ "children" │ "children" │ "CREATE TABLE \"children\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  \"title\" TEXT NOT NULL,\n  \"parentID\" TEXT\n    NOT NULL\n    REFERENCES \"parents\"(\"id\")\n    ON DELETE CASCADE\n    ON UPDATE CASCADE\n) STRICT" │
                │ "table" │ "parents"  │ "parents"  │ "CREATE TABLE \"parents\" ( -- Comment\n  -- Comment\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()), -- Comment\n  -- Comment\n  \"title\" TEXT NOT NULL -- Comment\n  -- Comment\n) STRICT -- Comment\n-- Comment"                      │
                │ "table" │ "tags"     │ "tags"     │ "CREATE TABLE \"tags\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  \"title\" TEXT NOT NULL\n) STRICT"                                                                                                                           │
                └─────────┴────────────┴────────────┴────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
                """#
            }
            await snapshot(as: .rows(in: database)) {
                Parent.all
            } matches: {
                """
                ┌─────────────────────────────────────────────┐
                │ Parent(                                     │
                │   id: e3f34557-843a-17cc-eefc-5287c1748c09, │
                │   title: "foo"                              │
                │ )                                           │
                ├─────────────────────────────────────────────┤
                │ Parent(                                     │
                │   id: c7124241-65eb-5fe6-6ff9-f0c635774c58, │
                │   title: "bar"                              │
                │ )                                           │
                ├─────────────────────────────────────────────┤
                │ Parent(                                     │
                │   id: a68a6896-42fb-a9b3-faa6-7a3eade7a3a6, │
                │   title: "baz"                              │
                │ )                                           │
                └─────────────────────────────────────────────┘
                """
            }
            await snapshot(as: .rows(in: database)) {
                Child.all
            } matches: {
                """
                ┌──────────────────────────────────────────────────┐
                │ Child(                                           │
                │   id: 1f25bedb-f6c8-ab65-b903-abd88666532f,      │
                │   title: "foo",                                  │
                │   parentID: e3f34557-843a-17cc-eefc-5287c1748c09 │
                │ )                                                │
                ├──────────────────────────────────────────────────┤
                │ Child(                                           │
                │   id: d3d40da9-333a-336f-ed13-df6610efe414,      │
                │   title: "bar",                                  │
                │   parentID: c7124241-65eb-5fe6-6ff9-f0c635774c58 │
                │ )                                                │
                ├──────────────────────────────────────────────────┤
                │ Child(                                           │
                │   id: f7343f46-fccf-a95e-5bd4-df2700e0e2c2,      │
                │   title: "baz",                                  │
                │   parentID: a68a6896-42fb-a9b3-faa6-7a3eade7a3a6 │
                │ )                                                │
                └──────────────────────────────────────────────────┘
                """
            }
            await snapshot(as: .rows(in: database)) {
                Tag.select(\.title)
            } matches: {
                """
                ┌────────────┐
                │ "personal" │
                │ "business" │
                └────────────┘
                """
            }
        }

        @Test func `rejects a non-integer primary key`() async throws {
            try await database.write { db in
                try #sql(
                    """
                    CREATE TABLE "phoneNumbers" (
                      "number" TEXT NOT NULL PRIMARY KEY
                    )
                    """
                )
                .execute(db)
                try #sql(
                    """
                    INSERT INTO "phoneNumbers"
                    VALUES
                    ('212-555-1234')
                    """
                )
                .execute(db)
            }

            let error = await #expect(throws: (any Swift.Error).self) {
                try await migrate(tables: Phone.self)
            }
            #expect(error.map(describe) == "Invalid primary key. The table must have either no primary key or a single integer primary key to migrate.")
            await snapshot(as: .rows(in: database)) {
                objects
            } matches: {
                #"""
                ┌─────────┬────────────────┬────────────────┬──────────────────────────────────────────────────────────────────────────────┐
                │ "table" │ "phoneNumbers" │ "phoneNumbers" │ "CREATE TABLE \"phoneNumbers\" (\n  \"number\" TEXT NOT NULL PRIMARY KEY\n)" │
                └─────────┴────────────────┴────────────────┴──────────────────────────────────────────────────────────────────────────────┘
                """#
            }
            await snapshot(as: .rows(in: database)) {
                Phone.all
            } matches: {
                """
                ┌──────────────────────────┐
                │ Phone(                   │
                │   number: "212-555-1234" │
                │ )                        │
                └──────────────────────────┘
                """
            }
        }

        @Test func `rejects a compound primary key`() async throws {
            try await database.write { db in
                try #sql(
                    """
                    CREATE TABLE "parents" (
                      "id" INTEGER,
                      "title" TEXT NOT NULL,

                      PRIMARY KEY("id", "title")
                    ) STRICT
                    """
                )
                .execute(db)
            }

            let error = await #expect(throws: (any Swift.Error).self) {
                try await migrate(tables: Parent.self)
            }
            #expect(error.map(describe) == "Invalid primary key. The table must have either no primary key or a single integer primary key to migrate.")
        }

        @Test func `adds a primary key with a custom name`() async throws {
            try await database.write { db in
                try #sql(
                    """
                    CREATE TABLE "users" (
                      "name" TEXT NOT NULL
                    )
                    """
                )
                .execute(db)
                try #sql(
                    """
                    INSERT INTO "users"
                    VALUES
                    ('blob'), ('blob jr'), ('blob sr')
                    """
                )
                .execute(db)
            }

            try await migrate(tables: User.self)

            await snapshot(as: .rows(in: database)) {
                objects
            } matches: {
                #"""
                ┌─────────┬─────────┬─────────┬───────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
                │ "table" │ "users" │ "users" │ "CREATE TABLE \"users\" (\n  \"identifier\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  \"name\" TEXT NOT NULL\n)" │
                └─────────┴─────────┴─────────┴───────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
                """#
            }
            await snapshot(as: .rows(in: database)) {
                User.select(\.name)
            } matches: {
                """
                ┌───────────┐
                │ "blob"    │
                │ "blob jr" │
                │ "blob sr" │
                └───────────┘
                """
            }
        }

        @Test func `recreates indices and triggers`() async throws {
            try await database.write { db in
                try #sql(
                    """
                    CREATE TABLE "parents" (
                      "id" INTEGER PRIMARY KEY AUTOINCREMENT,
                      "title" TEXT NOT NULL
                    ) STRICT
                    """
                )
                .execute(db)
                try #sql(
                    """
                    CREATE INDEX "parents_name" ON "parents"("title")
                    """
                )
                .execute(db)
                try #sql(
                    """
                    CREATE TRIGGER "parents_trigger" AFTER UPDATE ON "parents" BEGIN
                      SELECT 1;
                    END
                    """
                )
                .execute(db)
            }

            try await migrate(tables: Parent.self)

            await snapshot(as: .rows(in: database)) {
                objects
            } matches: {
                #"""
                ┌───────────┬───────────────────┬───────────┬─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
                │ "table"   │ "parents"         │ "parents" │ "CREATE TABLE \"parents\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  \"title\" TEXT NOT NULL\n) STRICT" │
                │ "index"   │ "parents_name"    │ "parents" │ "CREATE INDEX \"parents_name\" ON \"parents\"(\"title\")"                                                                                       │
                │ "trigger" │ "parents_trigger" │ "parents" │ "CREATE TRIGGER \"parents_trigger\" AFTER UPDATE ON \"parents\" BEGIN\n  SELECT 1;\nEND"                                                        │
                └───────────┴───────────────────┴───────────┴─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
                """#
            }
        }

        @Test func `migrates lowercase unquoted schemas`() async throws {
            try await database.write { db in
                try #sql(
                    """
                    create table parents (
                      id integer primary key autoincrement,
                      title text not null
                    ) strict
                    """
                )
                .execute(db)
                try #sql(
                    """
                    create table children (
                      id integer primary key autoincrement,
                      title text not null,
                      parentID integer not null references parents(id) on delete cascade
                    ) strict
                    """
                )
                .execute(db)
                try #sql(
                    """
                    create table tags (
                      title text not null
                    ) strict
                    """
                )
                .execute(db)
                try seed(db)
            }

            try await migrate()

            await snapshot(as: .rows(in: database)) {
                objects
            } matches: {
                #"""
                ┌─────────┬────────────┬────────────┬──────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
                │ "table" │ "children" │ "children" │ "CREATE TABLE \"children\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  title text not null,\n  parentID TEXT not null references parents(id) on delete cascade\n) strict" │
                │ "table" │ "parents"  │ "parents"  │ "CREATE TABLE \"parents\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  title text not null\n) strict"                                                                      │
                │ "table" │ "tags"     │ "tags"     │ "CREATE TABLE \"tags\" (\n  \"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()),\n  title text not null\n) strict"                                                                         │
                └─────────┴────────────┴────────────┴──────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
                """#
            }
            await snapshot(as: .rows(in: database)) {
                Parent.all
            } matches: {
                """
                ┌─────────────────────────────────────────────┐
                │ Parent(                                     │
                │   id: e3f34557-843a-17cc-eefc-5287c1748c09, │
                │   title: "foo"                              │
                │ )                                           │
                ├─────────────────────────────────────────────┤
                │ Parent(                                     │
                │   id: c7124241-65eb-5fe6-6ff9-f0c635774c58, │
                │   title: "bar"                              │
                │ )                                           │
                ├─────────────────────────────────────────────┤
                │ Parent(                                     │
                │   id: a68a6896-42fb-a9b3-faa6-7a3eade7a3a6, │
                │   title: "baz"                              │
                │ )                                           │
                └─────────────────────────────────────────────┘
                """
            }
            await snapshot(as: .rows(in: database)) {
                Child.all
            } matches: {
                """
                ┌──────────────────────────────────────────────────┐
                │ Child(                                           │
                │   id: 1f25bedb-f6c8-ab65-b903-abd88666532f,      │
                │   title: "foo",                                  │
                │   parentID: e3f34557-843a-17cc-eefc-5287c1748c09 │
                │ )                                                │
                ├──────────────────────────────────────────────────┤
                │ Child(                                           │
                │   id: d3d40da9-333a-336f-ed13-df6610efe414,      │
                │   title: "bar",                                  │
                │   parentID: c7124241-65eb-5fe6-6ff9-f0c635774c58 │
                │ )                                                │
                ├──────────────────────────────────────────────────┤
                │ Child(                                           │
                │   id: f7343f46-fccf-a95e-5bd4-df2700e0e2c2,      │
                │   title: "baz",                                  │
                │   parentID: a68a6896-42fb-a9b3-faa6-7a3eade7a3a6 │
                │ )                                                │
                └──────────────────────────────────────────────────┘
                """
            }
            await snapshot(as: .rows(in: database)) {
                Tag.all
            } matches: {
                """
                ┌─────────────────────────────────────────────┐
                │ Tag(                                        │
                │   id: 00000000-0000-0000-0000-000000000001, │
                │   title: "personal"                         │
                │ )                                           │
                ├─────────────────────────────────────────────┤
                │ Tag(                                        │
                │   id: 00000000-0000-0000-0000-000000000002, │
                │   title: "business"                         │
                │ )                                           │
                └─────────────────────────────────────────────┘
                """
            }
        }

        @Test func `refuses a table without a primary key that has a column of the key's name`() async throws {
            try await database.write { db in
                try #sql(#"CREATE TABLE "tags" ("ID" INTEGER, "title" TEXT NOT NULL)"#).execute(db)
            }

            let error = await #expect(throws: (any Swift.Error).self) {
                try await migrate(tables: Tag.self)
            }
            #expect(error.map(describe) == SQLite.Rekeying.Error.invalidPrimaryKey.description)
        }

        private func refusal(
            _ statements: String...,
            enforced: Bool = false,
            _ body: @Sendable (borrowing SQLite.Connection) throws(SQLite.Rekeying.Error) -> Void
        ) async throws -> SQLite.Rekeying.Error? {
            try await database.write(transaction: .omitted) { db in
                for statement in ["PRAGMA foreign_keys = OFF"] + statements { try #sql("\(raw: statement)").execute(db) }
                try #sql("PRAGMA foreign_keys = \(raw: enforced ? "ON" : "OFF")").execute(db)
                do throws(SQLite.Rekeying.Error) {
                    try body(db)
                    return nil
                } catch {
                    return error
                }
            }
        }

        @Test func `a table that cannot take a UUID key is refused with the reason`() async throws {
            let parents = "CREATE TABLE parents (id INTEGER PRIMARY KEY, title TEXT NOT NULL)"
            let children = "CREATE TABLE children (id INTEGER PRIMARY KEY, title TEXT, parentID INTEGER REFERENCES parents (id))"

            let typed = try await refusal("CREATE TABLE counters (id INTEGER PRIMARY KEY, title TEXT)") { db throws(SQLite.Rekeying.Error) in
                try SQLite.Rekeying.run(db, primaryKeys: Counter.self)
            }
            guard case .invalidPrimaryKey = typed else {
                Issue.record("\(String(describing: typed))")
                return
            }

            let missing = try await refusal { db throws(SQLite.Rekeying.Error) in try SQLite.Rekeying.run(db, primaryKeys: Tag.self) }
            #expect(missing?.description == "Table not found. The table 'tags' does not exist in the database.")

            let alone = try await refusal(parents, children) { db throws(SQLite.Rekeying.Error) in try SQLite.Rekeying.run(db, primaryKeys: Child.self) }
            #expect(alone?.description == "Invalid foreign key. All foreign keys must reference tables included in this migration.")

            let enforced = try await refusal(enforced: true) { db throws(SQLite.Rekeying.Error) in try SQLite.Rekeying.run(db, primaryKeys: Parent.self) }
            guard case .rebuild(.foreignKeysEnforced) = enforced else {
                Issue.record("\(String(describing: enforced))")
                return
            }
            #expect(enforced?.description == SQLite.Rebuild.Error.foreignKeysEnforced.description)

            let dangling = try await refusal("INSERT INTO children VALUES (1, 'lost', 9), (2, 'gone', 9)") { db throws(SQLite.Rekeying.Error) in
                try SQLite.Rekeying.run(db, primaryKeys: Parent.self, Child.self)
            }
            #expect(dangling?.description == "children's reference to parents has a violation.\nchildren's reference to parents has a violation.")
        }

        @Test func `an error of SQLite is given as it is, and a virtual table has no schema to read`() async throws {
            let unregistered = try await refusal { db throws(SQLite.Rekeying.Error) in
                db.remove(function: $customUUID)
                try SQLite.Rekeying.run(db, primaryKeys: Tag.self, uuid: $customUUID)
            }
            #expect(unregistered?.description.contains("no such function: customUUID") == true)

            let checked = try await refusal("CREATE TABLE tags (id INTEGER PRIMARY KEY, title TEXT CHECK (typeof(id) = 'integer'))", "INSERT INTO tags VALUES (1, 'x')") {
                db throws(SQLite.Rekeying.Error) in try SQLite.Rekeying.run(db, primaryKeys: Tag.self)
            }
            guard case .database(let failure) = checked else {
                Issue.record("\(String(describing: checked))")
                return
            }
            #expect(failure.code == .constraint)

            let virtual = try await refusal("DROP TABLE tags", "CREATE VIRTUAL TABLE tags USING fts5(title)") { db throws(SQLite.Rekeying.Error) in
                try SQLite.Rekeying.run(db, primaryKeys: Tag.self)
            }
            #expect(virtual?.description == "The table's schema could not be read.")
        }

        @Test func `without a function of the caller the keys come from uuid()`() async throws {
            let refusal = try await refusal("CREATE TABLE tags (title TEXT NOT NULL)", "INSERT INTO tags VALUES ('old')") { db throws(SQLite.Rekeying.Error) in
                try SQLite.Rekeying.run(db, primaryKeys: Tag.self)
            }
            #expect(refusal == nil)
            try await database.write { db in try #sql("INSERT INTO tags (title) VALUES ('new')").execute(db) }
            let titles = try await database.read { db in try Tag.all.order(by: \.title).select(\.title).fetch.all(db) }
            #expect(titles == ["new", "old"])
        }

        @Test(arguments: [
            "CREATE INDEX i ON t (a)", "CREATE TABLE", "CREATE TABLE (a)", "CREATE TABLE t", "CREATE TABLE t (a INTEGER", "CREATE TABLE t (\"a INTEGER)",
            "CREATE TABLE t (a TEXT DEFAULT 'x)",
        ])
        func `a schema that is no whole CREATE TABLE is a syntax error`(schema: String) {
            #expect(throws: SQLite.Rekeying.Error.self) {
                _ = try schema.rewritten(dropUniqueConstraints: true, oldPrimaryKey: nil, newPrimaryKey: "id", foreignKeys: [], uuidFunction: "uuid")
            }
        }

        @Test(arguments: [
            (#"(a TEXT UNIQUE, b TEXT)"#, #"(a TEXT, b TEXT)"#),
            (#"("a""b" TEXT UNIQUE ON CONFLICT ROLLBACK, b TEXT DEFAULT 'it''s, UNIQUE')"#, #"("a""b" TEXT, b TEXT DEFAULT 'it''s, UNIQUE')"#),
            (#"(a TEXT UNIQUE ON CONFLICT NEVER, b TEXT)"#, #"(a TEXT UNIQUE ON CONFLICT NEVER, b TEXT)"#),
            (#"(a TEXT CHECK (a IN ('x', (1), 'y')) UNIQUE)"#, #"(a TEXT CHECK (a IN ('x', (1), 'y')))"#),
            ("(\"\u{301}a, b\" TEXT UNIQUE, b TEXT)", "(\"\u{301}a, b\" TEXT, b TEXT)"),
            ("(a TEXT DEFAULT '\u{301}, UNIQUE' UNIQUE, b TEXT)", "(a TEXT DEFAULT '\u{301}, UNIQUE', b TEXT)"),
            (#"(a INTEGER, b TEXT, FOREIGN KEY (a) REFERENCES t (a), UNIQUE (b))"#, #"(a INTEGER, b TEXT, FOREIGN KEY (a) REFERENCES t (a))"#),
        ])
        func `UNIQUE is taken out of a column with its conflict clause, and nothing else is`(columns: String, expected: String) throws {
            let schema = try "CREATE TABLE IF NOT EXISTS t \(columns)"
                .rewritten(dropUniqueConstraints: true, oldPrimaryKey: nil, newPrimaryKey: "id", foreignKeys: [], uuidFunction: "uuid")
            #expect(schema == " (\"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"())," + expected.dropFirst())
        }

        @Test(arguments: [
            (#"("a""b" INTEGER)"#, #"("a""b" TEXT)"#),
            ("(key REFERENCES t (id))", "(key REFERENCES t (id))"),
            ("(x TEXT -- one, isn't it (\n, key INTEGER)", "(x TEXT -- one, isn't it (\n, key TEXT)"),
            ("(x TEXT /* one, isn't it ( */, /* the key */ key INTEGER)", "(x TEXT /* one, isn't it ( */, /* the key */ key TEXT)"),
            ("(x TEXT CHECK (x > '' -- isn't it\n), key INTEGER)", "(x TEXT CHECK (x > '' -- isn't it\n), key TEXT)"),
        ])
        func `a column that refers to a new key becomes text, however its name and the comments before it are written`(columns: String, expected: String) throws {
            let schema = try "CREATE TABLE t \(columns)"
                .rewritten(dropUniqueConstraints: false, oldPrimaryKey: nil, newPrimaryKey: "id", foreignKeys: ["a\"b", "key"], uuidFunction: "uuid")
            #expect(schema == " (\"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"())," + expected.dropFirst())
        }

        @Test func `the function that makes the keys is gone afterwards`() async throws {
            _ = try await refusal("CREATE TABLE tags (title TEXT NOT NULL)") { db throws(SQLite.Rekeying.Error) in
                try SQLite.Rekeying.run(db, primaryKeys: Tag.self)
            }
            await #expect(throws: (any Swift.Error).self) {
                try await database.write { db in try #sql("SELECT rulecodes_rekeying_backfillUUID(1, 'a', 'b')").execute(db) }
            }
        }

        @Test func `migrates a schema without spaces, with brackets and with comments that end in CRLF`() async throws {
            try await database.write { db in
                try #sql("CREATE TABLE parents(id INTEGER PRIMARY KEY,title)").execute(db)
                try #sql("CREATE TABLE [children]([id] INTEGER PRIMARY KEY,title,[parentID] INTEGER REFERENCES parents(id))").execute(db)
                let tags = "CREATE TABLE tags( -- the tags\r\ntitle TEXT)"
                try #sql("\(raw: tags)").execute(db)
                try seed(db)
            }

            try await migrate()

            let schemas = try await database.read { db in
                try SQLite.Schema.where { !$0.name.like("sqlite_%") }.order(by: \.name).select(\.sql).fetch.all(db)
            }
            #expect(
                schemas == [
                    #"CREATE TABLE "children" ("id" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT ("uuid"()),title,[parentID] TEXT REFERENCES parents(id))"#,
                    #"CREATE TABLE "parents" ("id" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT ("uuid"()),title)"#,
                    "CREATE TABLE \"tags\" ( -- the tags\r\n\"id\" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (\"uuid\"()), \r\ntitle TEXT)",
                ]
            )
        }

        private func seed(_ db: borrowing SQLite.Connection) throws {
            try #sql(
                """
                INSERT INTO "parents"
                ("title")
                VALUES
                ('foo'), ('bar'), ('baz')
                """
            )
            .execute(db)
            try #sql(
                """
                INSERT INTO "children"
                ("title", "parentID")
                VALUES
                ('foo', 1), ('bar', 2), ('baz', 3)
                """
            )
            .execute(db)
            try #sql(
                """
                INSERT INTO "tags"
                ("title")
                VALUES
                ('personal'), ('business')
                """
            )
            .execute(db)
        }

        private var objects: some SQL.Statement<(String, String, String, String?)> {
            SQLite.Schema
                .where { !$0.name.like("sqlite_%") }
                .order(by: \.name)
                .select { ($0.type, $0.name, $0.table, $0.sql) }
        }

        private func describe(_ error: any Swift.Error) -> String {
            switch error {
            case let failure as SQLite.Rekeying.Error: failure.description
            case ISO.`9075`.`3`.Failure<SQLite.Rekeying.Error>.body(let failure): failure.description
            case ISO.`9075`.`3`.Failure<any Swift.Error>.body(let failure): describe(failure)
            default: String(describing: error)
            }
        }

        private func migrate() async throws {
            try await migrate(tables: Parent.self, Child.self, Tag.self)
        }

        private func migrate<each T: SQL.Keyed.Table>(
            tables: repeat (each T).Type
        ) async throws
        where
            repeat (each T).PrimaryKey: SQLite.Affinity.`Protocol`,
            repeat (each T).Definition.Primary: SQL.Columns.Expression
        {
            try await database.write(transaction: .omitted) { db in
                try #sql("PRAGMA foreign_keys = OFF").execute(db)
                try db.transaction {
                    try SQLite.Rekeying.run(
                        db,
                        primaryKeys: repeat each tables,
                        uuid: $uuid
                    )
                    return .commit
                }
                try #sql("PRAGMA foreign_keys = ON").execute(db)
            }
        }
    }

    final class Incrementing: Sendable {
        private let count = Atomic<UInt64>(0)

        func callAsFunction() -> IETF.RFC.`9562`.UUID {
            let value = count.add(1, ordering: .sequentiallyConsistent).oldValue
            func byte(_ shift: UInt64) -> UInt8 { UInt8(truncatingIfNeeded: value >> shift) }
            return .init(bytes: (0, 0, 0, 0, 0, 0, 0, 0, byte(56), byte(48), byte(40), byte(32), byte(24), byte(16), byte(8), byte(0)))
        }
    }
#endif
