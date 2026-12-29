#if SQL
    import ISO_9075_3
    import Path
    import SQL
    import SQL_Macros
    import SQL_Migrations
    import SQLite
    import SQLite_Rebuild
    import SQLite_SQL
    import Testing

    @Suite struct `SQLite.Rebuild Tests` {
        private static let schema = [
            #"CREATE TABLE "lists" ("id" INTEGER PRIMARY KEY AUTOINCREMENT, "title" TEXT, "size" TEXT NOT NULL DEFAULT '1') STRICT"#,
            #"CREATE TABLE "items" ("id" INTEGER PRIMARY KEY, "list" INTEGER NOT NULL REFERENCES "lists" ("id") ON DELETE CASCADE)"#,
            #"CREATE INDEX "lists_title" ON "lists" ("title")"#,
            #"CREATE VIEW "titles" AS SELECT "title" FROM "lists""#,
            #"CREATE TABLE "log" ("title" TEXT)"#,
            #"CREATE TRIGGER "lists_added" AFTER INSERT ON "lists" BEGIN INSERT INTO "log" VALUES (new."title"); END"#,
            #"INSERT INTO "lists" ("id", "title", "size") VALUES (1, 'Groceries', '3'), (7, 'Errands', '4'), (9, 'Gone', '5')"#,
            #"DELETE FROM "lists" WHERE "id" = 9"#,
            #"INSERT INTO "items" VALUES (1, 1), (2, 7)"#,
        ]

        private static let resized = SQLite.Rebuild(
            "lists",
            as: #"("id" INTEGER PRIMARY KEY AUTOINCREMENT, "title" TEXT NOT NULL, "size" INTEGER NOT NULL DEFAULT 2 CHECK ("size" > 0)) STRICT"#,
            filling: ["size": #"CAST("size" AS INTEGER)"#]
        )

        private static func seeded(at path: Path::Path? = nil, _ more: [String] = []) async throws -> SQLite.Database {
            let database = try SQLite.Database(path: path)
            let statements = schema + more
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                for statement in statements { _ = try connection.execute(ISO.`9075`.`2`.Fragment(statement)) }
            }
            return database
        }

        private static func texts(_ query: String, in database: SQLite.Database) async throws -> [String] {
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try connection.fetchAll(ISO.`9075`.`2`.Fragment(query)) { row throws(ISO.`9075`.`3`.Error) in
                    guard case .text(let text) = try row.value(at: 0) else { throw .decoding("a text") }
                    return text
                }
            }
        }

        private static func state(of database: SQLite.Database) async throws -> [String] {
            try await texts(
                """
                SELECT "sql" FROM sqlite_master WHERE "sql" IS NOT NULL \
                UNION ALL SELECT "id" || ' ' || ifnull("title", '-') || ' ' || "size" FROM "lists" \
                UNION ALL SELECT "name" || ' ' || "seq" FROM sqlite_sequence
                """,
                in: database
            )
        }

        private static func rebuild(_ rebuild: SQLite.Rebuild, in database: SQLite.Database) async throws {
            try await database.alter { connection throws(SQLite.Rebuild.Error) in try connection.rebuild([rebuild]) }
        }

        private static func refusal(of rebuild: SQLite.Rebuild, _ more: [String] = []) async throws -> SQLite.Rebuild.Error? {
            let database = try await seeded(more)
            let before = try await state(of: database)
            var refusal: SQLite.Rebuild.Error?
            do throws(ISO.`9075`.`3`.Failure<SQLite.Rebuild.Error>) {
                try await database.alter { connection throws(SQLite.Rebuild.Error) in try connection.rebuild([rebuild]) }
            } catch {
                guard case .body(let error) = error else { throw error }
                refusal = error
            }
            #expect(try await state(of: database) == before)
            return refusal
        }

        @Test func `a column takes a new type, default, NOT NULL and CHECK, and keeps its rows`() async throws {
            let database = try await Self.seeded()
            try await Self.rebuild(Self.resized, in: database)

            let rows = try await Self.texts(#"SELECT "id" || ' ' || typeof("size") || "size" FROM "lists" ORDER BY "id""#, in: database)
            #expect(rows == ["1 integer3", "7 integer4"])
            await #expect(throws: ISO.`9075`.`3`.Error.self) {
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    _ = try connection.execute(#"INSERT INTO "lists" ("title", "size") VALUES ('None', 0)"#)
                }
            }
        }

        @Test func `a column that is renamed is filled from the old one, which is dropped`() async throws {
            let database = try await Self.seeded()
            try await Self.rebuild(
                SQLite.Rebuild("items", as: #"("id" INTEGER PRIMARY KEY, "owner" INTEGER NOT NULL REFERENCES "lists" ("id"))"#, filling: ["owner": #""list""#], dropping: ["list"]),
                in: database
            )

            #expect(try await Self.texts(#"SELECT "id" || ' ' || "owner" FROM "items""#, in: database) == ["1 1", "2 7"])
        }

        @Test func `a rebuild that would lose a column or a row is refused`() async throws {
            let unplaced = try await Self.refusal(of: SQLite.Rebuild("items", as: #"("id" INTEGER PRIMARY KEY, "owner" INTEGER)"#))
            #expect(unplaced == .unplacedColumn(table: "items", column: "list"))

            let ignored = try await Self.refusal(
                of: SQLite.Rebuild("items", as: #"("id" INTEGER PRIMARY KEY, "list" INTEGER, "kind" INTEGER DEFAULT 1 UNIQUE ON CONFLICT IGNORE)"#)
            )
            #expect(ignored == .lostRows(table: "items", count: 1))
        }

        @Test func `indices, triggers, temporary triggers and views are there afterwards`() async throws {
            let database = try await Self.seeded()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.execute(
                    #"CREATE TEMP TRIGGER "seen" AFTER UPDATE OF "title" ON "lists" BEGIN INSERT INTO "log" VALUES (new."title"); END"#
                )
            }
            try await Self.rebuild(Self.resized, in: database)

            let names = try await Self.texts(#"SELECT "name" FROM sqlite_master WHERE "type" IN ('index', 'trigger', 'view') ORDER BY "name""#, in: database)
            #expect(names == ["lists_added", "lists_title", "titles"])
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.execute(#"UPDATE "lists" SET "title" = 'Food' WHERE "id" = 1"#)
            }
            #expect(try await Self.texts(#"SELECT "title" FROM "log" ORDER BY "rowid" DESC LIMIT 1"#, in: database) == ["Food"])
            #expect(try await Self.texts(#"SELECT "title" FROM "titles" ORDER BY "title""#, in: database) == ["Errands", "Food"])
        }

        @Test(arguments: [
            (#"CREATE VIEW "sizes" AS SELECT "size" FROM "lists""#, SQLite.Rebuild.Object.view, "sizes"),
            (#"CREATE INDEX "lists_size" ON "lists" ("size")"#, .index, "lists_size"),
            (#"CREATE TRIGGER "sized" AFTER UPDATE OF "size" ON "lists" BEGIN SELECT 1; END"#, .trigger, "sized"),
            (#"CREATE TRIGGER "resized" AFTER DELETE ON "items" BEGIN UPDATE "lists" SET "size" = 1; END"#, .trigger, "resized"),
            (#"CREATE TRIGGER "copied" AFTER DELETE ON "log" BEGIN INSERT INTO "lists" VALUES (NULL, 'x', 1); END"#, .trigger, "copied"),
        ])
        func `what no longer fits the new definition is refused by name`(statement: String, object: SQLite.Rebuild.Object, name: String) async throws {
            let narrowed = SQLite.Rebuild("lists", as: #"("id" INTEGER PRIMARY KEY AUTOINCREMENT, "title" TEXT)"#, dropping: ["size"])
            let refusal = try await Self.refusal(of: narrowed, [statement])

            guard case .unfit(let refused, let named, _) = refusal else {
                Issue.record("refused with \(String(describing: refusal))")
                return
            }
            #expect(refused == object)
            #expect(named == name)
        }

        @Test(arguments: [
            (SQLite.Rebuild("none", as: #"("id")"#), SQLite.Rebuild.Error.tableNotFound("none")),
            (SQLite.Rebuild("TITLES", as: #"("title")"#), .virtualTable("titles")),
            (SQLite.Rebuild("log", as: #"("title" TEXT)"#, filling: ["text": "1"]), .unknownColumn(table: "log", column: "text")),
            (SQLite.Rebuild("log", as: #"("title" TEXT)"#, dropping: ["text"]), .unknownColumn(table: "log", column: "text")),
            (SQLite.Rebuild("log", as: #"("title" TEXT)"#, dropping: ["title"]), .unknownColumn(table: "log", column: "title")),
        ])
        func `a table or a column that is not there is refused by name`(rebuild: SQLite.Rebuild, reason: SQLite.Rebuild.Error) async throws {
            #expect(try await Self.refusal(of: rebuild) == reason)
        }

        @Test func `an index that the new values break is refused with SQLite's reason`() async throws {
            let same = SQLite.Rebuild("lists", as: #"("id" INTEGER PRIMARY KEY AUTOINCREMENT, "title" TEXT, "size" TEXT)"#, filling: ["title": "'same'"])
            let refusal = try await Self.refusal(of: same, [#"CREATE UNIQUE INDEX "lists_unique" ON "lists" ("title")"#])

            #expect(refusal == .unfit(.index, name: "lists_unique", reason: "SQLite error 2067: UNIQUE constraint failed: lists.title"))
        }

        @Test(arguments: ["INSERT", "UPDATE", "DELETE"])
        func `a view of the row ids that go is refused, and a trigger on it is found by its own name`(event: String) async throws {
            let keyed = SQLite.Rebuild("items", as: #"("id" INTEGER PRIMARY KEY, "list" INTEGER) WITHOUT ROWID"#)
            let view = try await Self.refusal(of: keyed, [#"CREATE VIEW "numbers" AS SELECT "items"."rowid" AS "number" FROM "items""#])
            #expect(view == .unfit(.view, name: "numbers", reason: "SQLite error 1: no such column: items.rowid"))

            let trigger = try await Self.refusal(
                of: keyed,
                [#"CREATE TABLE "plain" ("x")"#, #"CREATE TRIGGER "numbered" AFTER \#(event) ON "plain" BEGIN DELETE FROM "items" WHERE "items"."rowid" = 1; END"#]
            )
            guard case .unfit(.trigger, "numbered", _) = trigger else {
                Issue.record("refused with \(String(describing: trigger))")
                return
            }
        }

        @Test func `two triggers that break together are refused by the name of their table`() async throws {
            let refusal = try await Self.refusal(
                of: SQLite.Rebuild("items", as: #"("id" INTEGER PRIMARY KEY, "list" INTEGER) WITHOUT ROWID"#),
                ["first", "second"].map { #"CREATE TRIGGER "\#($0)" AFTER DELETE ON "log" BEGIN DELETE FROM "items" WHERE "items"."rowid" = 1; END"# }
            )
            #expect(refusal == .unfit(.table, name: "log", reason: "SQLite error 1: no such column: items.rowid"))
        }

        @Test(arguments: ["0", "1"])
        func `a view that was broken before does not hide a column that goes, whatever the connection's setting`(legacy: String) async throws {
            let refusal = try await Self.refusal(
                of: SQLite.Rebuild("lists", as: #"("id" INTEGER PRIMARY KEY AUTOINCREMENT, "title" TEXT)"#, dropping: ["size"]),
                [#"CREATE VIEW "broken" AS SELECT "x" FROM "none""#, "PRAGMA legacy_alter_table = \(legacy)"]
            )
            guard case .database(let error) = refusal else {
                Issue.record("refused with \(String(describing: refusal))")
                return
            }
            #expect(error.message?.contains("broken") == true)
        }

        @Test func `a new dangling reference is found in a table without row ids`() async throws {
            let refusal = try await Self.refusal(
                of: SQLite.Rebuild("marks", as: #"("name" TEXT PRIMARY KEY, "list" INTEGER REFERENCES "lists" ("id")) WITHOUT ROWID"#, filling: ["list": "99"]),
                [#"CREATE TABLE "marks" ("name" TEXT PRIMARY KEY, "list" INTEGER) WITHOUT ROWID"#, #"INSERT INTO "marks" VALUES ('a', 1)"#]
            )
            #expect(refusal == .foreignKeyViolation(table: "marks", parent: "lists"))
        }

        @Test func `a table keeps its keys without row ids, and one that hides its row ids is refused`() async throws {
            let database = try await Self.seeded()
            try await Self.rebuild(SQLite.Rebuild("items", as: #"("id" INTEGER PRIMARY KEY, "list" INTEGER) WITHOUT ROWID"#), in: database)
            #expect(try await Self.texts(#"SELECT "id" || ' ' || "list" FROM "items""#, in: database) == ["1 1", "2 7"])

            let hidden = try await Self.refusal(
                of: SQLite.Rebuild("hidden", as: #"("rowid" TEXT, "_rowid_" TEXT, "oid" TEXT)"#),
                [#"CREATE TABLE "hidden" ("rowid", "_rowid_", "oid")"#]
            )
            #expect(hidden == .rowIDs("hidden"))
        }

        @Test func `an object that only holds the text of a removed column is kept`() async throws {
            let database = try await Self.seeded([#"CREATE VIEW "marks" AS SELECT 'rebuild_removed_0_' AS "mark""#])
            try await Self.rebuild(
                SQLite.Rebuild("lists", as: #"("id" INTEGER PRIMARY KEY AUTOINCREMENT, "title" TEXT)"#, dropping: ["size"]),
                in: database
            )
            #expect(try await Self.texts(#"SELECT "mark" FROM "marks""#, in: database) == ["rebuild_removed_0_"])
        }

        @Test func `a column that is filled under two spellings takes the first of them in order`() async throws {
            let database = try await Self.seeded()
            try await Self.rebuild(SQLite.Rebuild("log", as: #"("title" TEXT)"#, filling: ["title": "'lower'", "TITLE": "'upper'", "Title": "'mixed'"]), in: database)
            #expect(try await Self.texts(#"SELECT DISTINCT "title" FROM "log""#, in: database) == ["upper"])
        }

        @Test(arguments: [
            #"("id" INTEGER PRIMARY KEY, "title" TEXT, "size" TEXT -- AUTOINCREMENT\n)"#,
            #"("id" INTEGER PRIMARY KEY, /* an AUTOINCREMENT */ "title" TEXT, "size" TEXT)"#,
            #"("id" INTEGER PRIMARY KEY, "title" TEXT, "size" TEXT, [autoincrement] TEXT)"#,
            #"("id" INTEGER PRIMARY KEY, "title" TEXT, "size" TEXT DEFAULT 'no AUTOINCREMENT')"#,
            "(\"id\" INTEGER PRIMARY KEY, \"title\" TEXT, \"size\" TEXT DEFAULT '\u{301}no AUTOINCREMENT')",
        ])
        func `a counter is not kept by a definition that only mentions AUTOINCREMENT`(definition: String) async throws {
            let definition = ISO.`9075`.`2`.Fragment(definition.replacing("\\n", with: "\n"))
            #expect(try await Self.refusal(of: SQLite.Rebuild("lists", as: definition)) == .counter("lists"))
        }

        @Test(arguments: [
            (SQLite.Rebuild.Error.database(SQLite.Error(extendedCode: .busy)), "SQLite error 5"),
            (
                .foreignKeysEnforced,
                "A table is rebuilt with foreign keys off, or dropping it deletes the rows that refer to it. Rebuild inside SQLite.Database.alter or a migration."
            ),
            (.tableNotFound("t"), "Table not found. The table 't' does not exist in the database."),
            (.virtualTable("t"), "'t' is a virtual table or a view, which is not rebuilt."),
            (.unknownColumn(table: "t", column: "c"), "'t' has no column 'c' to fill in its new definition or to drop from its old one."),
            (.generatedColumn(table: "t", column: "c"), "'c' of 't' is generated by the new definition, so it cannot be filled."),
            (.unplacedColumn(table: "t", column: "c"), "The new definition of 't' has no column 'c'. Name it in `dropping` to give up its values."),
            (.storedValues(table: "t", column: "c"), "'c' of 't' becomes generated, which replaces its stored values. Drop the column first."),
            (.lostRows(table: "t", count: 3), "The new definition of 't' keeps 3 rows fewer than it was given, by a conflict clause."),
            (.rowIDs("t"), "The row ids of 't' would not be what they were."),
            (
                .counter("t"),
                "'t' counts its ids with AUTOINCREMENT and its new definition does not. Delete its row of sqlite_sequence first to give up the counter."
            ),
            (.unfit(.index, name: "i", reason: "it is old."), "The index 'i' no longer fits: it is old."),
            (.foreignKeyViolation(table: "t", parent: "p"), "'t' has a row whose reference to 'p' refers to no row."),
        ])
        func `a refusal says what stands in the way, also as an error of a statement`(error: SQLite.Rebuild.Error, text: String) {
            #expect(error.description == text)
            if case .database(let failure) = error {
                #expect(ISO.`9075`.`3`.Error(error) == ISO.`9075`.`3`.Error(failure))
            } else {
                #expect(ISO.`9075`.`3`.Error(error) == .execution(text))
            }
        }

        @Test func `a reference of another table to a column that goes is refused with that table's name`() async throws {
            let narrowed = SQLite.Rebuild("lists", as: #"("id" INTEGER PRIMARY KEY AUTOINCREMENT, "title" TEXT)"#, dropping: ["size"])
            let refusal = try await Self.refusal(
                of: narrowed,
                [#"CREATE TABLE "sizes" ("size" TEXT REFERENCES "lists" ("size"))"#, #"CREATE UNIQUE INDEX "lists_size" ON "lists" ("size")"#]
            )

            guard case .unfit(.table, "sizes", _) = refusal else {
                Issue.record("refused with \(String(describing: refusal))")
                return
            }
        }

        @Test func `rows that refer to a rebuilt table are neither deleted nor left without it`() async throws {
            let database = try await Self.seeded()
            try await Self.rebuild(Self.resized, in: database)
            #expect(try await Self.texts(#"SELECT "id" || ' ' || "list" FROM "items""#, in: database) == ["1 1", "2 7"])

            let moved = try await Self.refusal(of: SQLite.Rebuild("items", as: #"("id" INTEGER PRIMARY KEY, "list" INTEGER REFERENCES "lists" ("id"))"#, filling: ["list": #""list" + 100"#]))
            #expect(moved == .foreignKeyViolation(table: "items", parent: "lists"))
        }

        @Test func `row ids and the counter of AUTOINCREMENT are kept`() async throws {
            let database = try await Self.seeded()
            try await Self.rebuild(Self.resized, in: database)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.execute(#"INSERT INTO "lists" ("title") VALUES ('New')"#)
            }

            #expect(try await Self.texts(#"SELECT "id" || ' ' || "title" FROM "lists" WHERE "title" = 'New'"#, in: database) == ["10 New"])
        }

        @Test func `a negative default before AUTOINCREMENT on one line does not hide the counter`() async throws {
            let database = try await Self.seeded()
            let reordered = SQLite.Rebuild("lists", as: #"("size" INTEGER NOT NULL DEFAULT -1, "id" INTEGER PRIMARY KEY AUTOINCREMENT, "title" TEXT)"#)
            try await Self.rebuild(reordered, in: database)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.execute(#"INSERT INTO "lists" ("title") VALUES ('New')"#)
            }

            #expect(try await Self.texts(#"SELECT "id" || ' ' || "size" FROM "lists" WHERE "title" = 'New'"#, in: database) == ["10 -1"])
        }

        @Test func `the counter of an empty table and the connection's setting for renames are as they were`() async throws {
            let database = try await Self.seeded([#"DELETE FROM "items""#, #"DELETE FROM "lists""#, "PRAGMA legacy_alter_table = 0"])
            try await Self.rebuild(Self.resized, in: database)
            let setting = try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.execute(#"INSERT INTO "lists" ("title") VALUES ('New')"#)
                return try connection.fetchAll("PRAGMA legacy_alter_table") { row throws(ISO.`9075`.`3`.Error) in try row.value(at: 0) }
            }
            #expect(setting == [.int(0)])
            #expect(try await Self.texts(#"SELECT "id" || ' ' || "title" FROM "lists""#, in: database) == ["10 New"])
        }

        @Test func `a change that would give up row ids or the counter is refused`() async throws {
            let counter = try await Self.refusal(of: SQLite.Rebuild("lists", as: #"("id" INTEGER PRIMARY KEY, "title" TEXT, "size" TEXT)"#))
            #expect(counter == .counter("lists"))

            let renumbered = try await Self.refusal(
                of: SQLite.Rebuild("items", as: #"("id" INTEGER PRIMARY KEY, "list" INTEGER)"#, filling: ["id": #""id" + 1"#])
            )
            #expect(renumbered == .rowIDs("items"))

            let hidden = try await Self.refusal(of: SQLite.Rebuild("log", as: #"("title" TEXT PRIMARY KEY) WITHOUT ROWID"#))
            #expect(hidden == .rowIDs("log"))
        }

        @Test func `a generated column is computed anew, and stored values are never replaced by one`() async throws {
            let database = try await Self.seeded()
            try await Self.rebuild(
                SQLite.Rebuild("items", as: #"("id" INTEGER PRIMARY KEY, "list" INTEGER, "double" INTEGER AS ("list" * 2))"#),
                in: database
            )
            #expect(try await Self.texts(#"SELECT CAST("double" AS TEXT) FROM "items""#, in: database) == ["2", "14"])

            let replaced = try await Self.refusal(of: SQLite.Rebuild("items", as: #"("id" INTEGER PRIMARY KEY, "list" INTEGER AS ("id"))"#))
            #expect(replaced == .storedValues(table: "items", column: "list"))

            let filled = try await Self.refusal(
                of: SQLite.Rebuild("items", as: #"("id" INTEGER PRIMARY KEY, "list" INTEGER, "double" AS ("list"))"#, filling: ["double": "1"])
            )
            #expect(filled == .generatedColumn(table: "items", column: "double"))
        }

        @Test func `a rebuild that fails halfway leaves the file as it was when it is opened again`() async throws {
            let path = try Scratch.path()
            let database = try await Self.seeded(at: path)
            let before = try await Self.state(of: database)
            let failing = SQLite.Rebuild("items", as: #"("id" INTEGER PRIMARY KEY, "list" INTEGER, "note" TEXT NOT NULL)"#)
            await #expect(throws: (any Swift.Error).self) {
                try await database.alter { connection throws(SQLite.Rebuild.Error) in try connection.rebuild([Self.resized, failing]) }
            }
            database.close()

            let reopened = try SQLite.Database(path: path)
            #expect(try await Self.state(of: reopened) == before)
            #expect(try await Self.texts(#"SELECT "name" FROM sqlite_master WHERE "name" LIKE 'rebuild%'"#, in: reopened).isEmpty)
        }

        @Test func `a migration rebuilds with foreign keys enforced as the configuration says`() async throws {
            var migrator = SQL.Migrator<SQLite.Database>()
            migrator.register("Create") { connection throws(ISO.`9075`.`3`.Error) in
                for statement in Self.schema { _ = try connection.execute(ISO.`9075`.`2`.Fragment(statement)) }
            }
            migrator.register("Resize") { connection throws(ISO.`9075`.`3`.Error) in
                do throws(SQLite.Rebuild.Error) {
                    try connection.rebuild([Self.resized])
                } catch {
                    throw ISO.`9075`.`3`.Error(error)
                }
            }
            for enforced in [true, false] {
                var configuration = SQLite.Configuration()
                configuration.foreignKeysEnabled = enforced
                let database = try SQLite.Database(configuration: configuration)
                try await migrator.migrate(database)

                #expect(try await Self.texts(#"SELECT CAST(count(*) AS TEXT) FROM "items""#, in: database) == ["2"])
                #expect(try await Self.texts(#"SELECT CAST("foreign_keys" AS TEXT) FROM pragma_foreign_keys"#, in: database) == [enforced ? "1" : "0"])
            }
        }

        @Test func `a rebuild with foreign keys enforced is refused`() async throws {
            let database = try await Self.seeded()
            var refusal: SQLite.Rebuild.Error?
            do throws(ISO.`9075`.`3`.Failure<SQLite.Rebuild.Error>) {
                try await database.write { connection throws(SQLite.Rebuild.Error) in try connection.rebuild([Self.resized]) }
            } catch {
                guard case .body(let error) = error else { throw error }
                refusal = error
            }
            #expect(refusal == .foreignKeysEnforced)
        }

        @Test func `a rebuild while a statement of its connection still writes is refused as busy`() async throws {
            let database = try await Self.seeded()
            let before = try await Self.state(of: database)
            let refusals = try await database.alter { connection throws(ISO.`9075`.`3`.Error) in
                try connection.fetchAll(#"UPDATE "lists" SET "size" = "size" WHERE "id" = 1 RETURNING "id""#) {
                    _ throws(ISO.`9075`.`3`.Error) -> SQLite.Rebuild.Error? in
                    do throws(SQLite.Rebuild.Error) {
                        try connection.rebuild([Self.resized])
                        return nil
                    } catch {
                        return error
                    }
                }
            }
            #expect(refusals.count == 1)
            guard case .database(let error)?? = refusals.first else {
                Issue.record("expected the database's error, got \(refusals)")
                return
            }
            #expect(error.code == .busy)
            #expect(try await Self.state(of: database) == before)
        }
    }
#endif
