#if SQL
    import ISO_9075_3
    import Path
    import SQL
    import SQLite
    import SQLite_SQL
    import SQLite_Test_Support
    import Synchronization
    import Testing

    @Suite struct `SQLite.Commit Tests` {
        typealias Changes = [String: SQLite.Commit.Change]

        static let schema = """
            CREATE TABLE item (id INTEGER PRIMARY KEY, name TEXT);
            CREATE TABLE part (id INTEGER PRIMARY KEY, item INTEGER REFERENCES item (id) ON DELETE CASCADE ON UPDATE CASCADE);
            CREATE TABLE plain (name TEXT);
            CREATE TABLE mark (name TEXT PRIMARY KEY, value INTEGER) WITHOUT ROWID;
            CREATE TABLE tag (id INTEGER PRIMARY KEY, name TEXT UNIQUE);
            CREATE TABLE label (id INTEGER PRIMARY KEY, name TEXT UNIQUE ON CONFLICT REPLACE);
            CREATE TABLE source (id INTEGER PRIMARY KEY, name TEXT);
            CREATE TABLE log (id INTEGER PRIMARY KEY, name TEXT);
            CREATE TABLE child (id INTEGER PRIMARY KEY REFERENCES source (id) ON UPDATE CASCADE);
            CREATE TRIGGER source_log AFTER INSERT ON source BEGIN INSERT INTO log (name) VALUES (new.name); END;
            CREATE TRIGGER source_tag AFTER UPDATE OF name ON source BEGIN INSERT OR REPLACE INTO tag (name) VALUES (new.name); END;
            CREATE TABLE ending (id INTEGER PRIMARY KEY);
            CREATE VIRTUAL TABLE note USING fts5(text);
            INSERT INTO item VALUES (1, 'a'), (2, 'b'), (3, 'c');
            INSERT INTO part VALUES (10, 1), (11, 1), (12, 2);
            INSERT INTO plain VALUES ('a'), ('b'), ('c');
            INSERT INTO mark VALUES ('a', 1);
            INSERT INTO tag VALUES (1, 'a'), (2, 'b');
            INSERT INTO label VALUES (1, 'a'), (2, 'b');
            INSERT INTO source VALUES (1, 'x'), (2, 'y');
            INSERT INTO child VALUES (1);
            INSERT INTO note VALUES ('one');
            """

        static let tables = ["item", "part", "plain", "mark", "tag", "label", "source", "log", "child", "note"]

        static let unreported: [(script: String, table: String)] = [
            ("INSERT INTO mark VALUES ('b', 2)", "mark"),
            ("UPDATE mark SET value = 3", "mark"),
            ("DELETE FROM mark WHERE name = 'a'", "mark"),
            ("DELETE FROM plain", "plain"),
            ("INSERT OR REPLACE INTO tag VALUES (9, 'a')", "tag"),
            ("REPLACE INTO tag VALUES (9, 'a')", "tag"),
            ("UPDATE OR REPLACE tag SET name = 'b' WHERE id = 1", "tag"),
            ("INSERT INTO label VALUES (9, 'a')", "label"),
            ("UPDATE source SET name = 'a' WHERE id = 2", "tag"),
            ("UPDATE item SET id = 9 WHERE id = 3", "item"),
            ("UPDATE plain SET rowid = 9 WHERE rowid = 3", "plain"),
            ("UPDATE source SET id = 9 WHERE id = 1", "child"),
            ("INSERT INTO note VALUES ('two')", "note"),
            ("DELETE FROM note WHERE rowid = 1", "note"),
            ("ALTER TABLE plain ADD COLUMN more TEXT", "plain"),
        ]

        static func database(file: Bool) async throws(ISO.`9075`.`3`.Error) -> SQLite.Database {
            let database = try Scratch.database(file: file)
            try await write(database, schema)
            return database
        }

        static func write(_ database: SQLite.Database, _ script: String) async throws(ISO.`9075`.`3`.Error) {
            try await database.write(transaction: .opened) { connection throws(ISO.`9075`.`3`.Error) in try connection.execute(script: script) }
        }

        static func changes(
            to asked: [String] = tables,
            file: Bool,
            _ body: (SQLite.Database) async throws(ISO.`9075`.`3`.Error) -> Void
        ) async throws(ISO.`9075`.`3`.Error) -> [Changes] {
            let database = try await database(file: file)
            defer { database.close() }
            let changes = database.changes(to: asked + ["ending"])
            try await body(database)
            try await write(database, "INSERT INTO ending VALUES (1)")
            var given: [Changes] = []
            for await commit in changes {
                if case .rows = commit.tables["ending"] { break }
                given.append(commit.tables.filter { $0.key != "ending" })
            }
            return given
        }

        static func changes(to asked: [String] = tables, file: Bool, _ script: String) async throws(ISO.`9075`.`3`.Error) -> [Changes] {
            try await changes(to: asked, file: file) { database throws(ISO.`9075`.`3`.Error) in try await write(database, script) }
        }

        @Test(arguments: [false, true])
        func `each commit gives the rows it inserted, updated and deleted`(file: Bool) async throws {
            let given = try await Self.changes(file: file) { database throws(ISO.`9075`.`3`.Error) in
                try await Self.write(database, "INSERT INTO item VALUES (7, 'x'), (8, 'y')")
                try await database.write(transaction: .opened) { connection throws(ISO.`9075`.`3`.Error) in
                    try connection.execute(sql: "UPDATE item SET name = ? WHERE id = 7", arguments: "z")
                    try connection.execute(sql: "DELETE FROM plain WHERE name = ?", arguments: "b")
                }
            }
            let expected: [Changes] = [["item": .rows([7: .inserted, 8: .inserted])], ["item": .rows([7: .updated]), "plain": .rows([2: .deleted])]]
            #expect(given == expected)
        }

        @Test(arguments: [false, true])
        func `rows changed by a trigger, a foreign key, an upsert and a copy are given`(file: Bool) async throws {
            let given = try await Self.changes(file: file) { database throws(ISO.`9075`.`3`.Error) in
                try await Self.write(database, "INSERT INTO source VALUES (5, 'z')")
                try await Self.write(database, "DELETE FROM item WHERE id = 1")
                try await Self.write(database, "INSERT INTO item VALUES (2, 'q') ON CONFLICT (id) DO UPDATE SET name = excluded.name")
                try await Self.write(database, "INSERT INTO log SELECT id + 10, name FROM item")
                try await Self.write(database, "UPDATE item SET name = replace(name, 'q', 'r') WHERE id = 2")
                _ = try await database.write(transaction: .opened) { connection throws(ISO.`9075`.`3`.Error) in
                    try Int.rows(connection, sql: "INSERT INTO item (name) VALUES ('s'), ('t') RETURNING id")
                }
            }
            let expected: [Changes] = [
                ["source": .rows([5: .inserted]), "log": .rows([3: .inserted])],
                ["item": .rows([1: .deleted]), "part": .rows([10: .deleted, 11: .deleted])],
                ["item": .rows([2: .updated])],
                ["log": .rows([12: .inserted, 13: .inserted])],
                ["item": .rows([2: .updated])],
                ["item": .rows([4: .inserted, 5: .inserted])],
            ]
            #expect(given == expected)
        }

        @Test(arguments: [false, true])
        func `several changes of one row in one transaction are given as one`(file: Bool) async throws {
            let given = try await Self.changes(
                file: file,
                """
                INSERT INTO item VALUES (7, 'x'); UPDATE item SET name = 'y' WHERE id = 7;
                INSERT INTO item VALUES (8, 'x'); DELETE FROM item WHERE id = 8;
                UPDATE item SET name = 'y' WHERE id = 1; DELETE FROM item WHERE id = 1;
                DELETE FROM item WHERE id = 2; INSERT INTO item VALUES (2, 'x');
                UPDATE item SET name = 'y' WHERE id = 3; UPDATE item SET name = 'z' WHERE id = 3;
                """
            )
            #expect(given.count == 1)
            let expected: SQLite.Commit.Change = .rows([7: .inserted, 1: .deleted, 2: .updated, 3: .updated])
            #expect(given.first?["item"] == expected)
            let undone = try await Self.changes(file: file, "INSERT INTO item VALUES (8, 'x'); DELETE FROM item WHERE id = 8")
            #expect(undone.isEmpty)
        }

        @Test(arguments: [false, true])
        func `nothing is given for a transaction that was rolled back`(file: Bool) async throws {
            struct Refusal: Swift.Error {}
            let given = try await Self.changes(file: file) { database throws(ISO.`9075`.`3`.Error) in
                do {
                    try await database.write(transaction: .opened) { connection in
                        try connection.execute(sql: "INSERT INTO item VALUES (7, 'x')")
                        try connection.execute(sql: "DELETE FROM plain")
                        throw Refusal()
                    }
                } catch {}
                do {
                    try await database.withRollback { connection throws(ISO.`9075`.`3`.Error) in
                        try connection.execute(sql: "INSERT INTO item VALUES (7, 'x')")
                    }
                } catch {}
                try await Self.write(database, "UPDATE item SET name = 'x' WHERE id = 99")
            }
            #expect(given.isEmpty)
        }

        @Test(arguments: [false, true])
        func `nothing is given for a savepoint that was rolled back`(file: Bool) async throws {
            let given = try await Self.changes(file: file) { database throws(ISO.`9075`.`3`.Error) in
                do throws(ISO.`9075`.`3`.Failure<any Swift.Error>) {
                    try await database.write(transaction: .opened) { connection in
                        try connection.execute(sql: "INSERT INTO item VALUES (7, 'x')")
                        try connection.savepoint {
                            try connection.execute(sql: "DELETE FROM item WHERE id = 7")
                            try connection.execute(sql: "DELETE FROM plain")
                            try connection.savepoint {
                                try connection.execute(sql: "INSERT INTO item VALUES (8, 'x')")
                                return .commit
                            }
                            return .rollback
                        }
                        try connection.savepoint {
                            try connection.execute(sql: "INSERT INTO item VALUES (9, 'x')")
                            return .commit
                        }
                    }
                } catch { throw .execution("\(error)") }
                try await Self.write(
                    database,
                    """
                    SAVEPOINT One; INSERT INTO item VALUES (20, 'x'); SAVEPOINT two; INSERT INTO item VALUES (21, 'x');
                    ROLLBACK TO one; INSERT INTO item VALUES (22, 'x'); RELEASE ONE;
                    """
                )
            }
            let expected: [Changes] = [["item": .rows([7: .inserted, 9: .inserted])], ["item": .rows([22: .inserted])]]
            #expect(given == expected)
        }

        @Test(arguments: [false, true])
        func `a commit gives the rows of the savepoints it left open`(file: Bool) async throws {
            let given = try await Self.changes(
                file: file,
                "INSERT INTO item VALUES (30, 'x'); SAVEPOINT one; INSERT INTO item VALUES (31, 'x'); SAVEPOINT two; DELETE FROM plain WHERE name = 'b'"
            )
            #expect(given == [["item": .rows([30: .inserted, 31: .inserted]), "plain": .rows([2: .deleted])]])
        }

        @Test(arguments: [false, true])
        func `a statement that failed gives no row, and the rest of its transaction does`(file: Bool) async throws {
            let given = try await Self.changes(file: file) { database throws(ISO.`9075`.`3`.Error) in
                try await database.write(transaction: .opened) { connection throws(ISO.`9075`.`3`.Error) in
                    do throws(ISO.`9075`.`3`.Error) {
                        try connection.execute(sql: "INSERT INTO item VALUES (7, 'x'), (8, 'x'), (1, 'x')")
                        Issue.record("a second row with one key was taken")
                    } catch {}
                    try connection.execute(sql: "INSERT INTO item VALUES (9, 'x')")
                    do throws(ISO.`9075`.`3`.Error) {
                        try connection.execute(sql: "INSERT OR FAIL INTO item VALUES (10, 'x'), (1, 'x')")
                        Issue.record("a second row with one key was taken")
                    } catch {}
                }
            }
            let expected: [Changes] = [["item": .rows([9: .inserted, 10: .inserted])]]
            #expect(given == expected)
        }

        @Test(arguments: [false, true])
        func `a write that holds its own transactions gives each commit apart`(file: Bool) async throws {
            let given = try await Self.changes(file: file) { database throws(ISO.`9075`.`3`.Error) in
                do throws(ISO.`9075`.`3`.Error) {
                    try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.`3`.Error) in
                        try connection.execute(
                            script: """
                                BEGIN; INSERT INTO item VALUES (7, 'x'); COMMIT;
                                BEGIN; INSERT INTO item VALUES (8, 'x'); ROLLBACK;
                                BEGIN; INSERT INTO item VALUES (9, 'x'); INSERT INTO item VALUES (10, 'x'); COMMIT;
                                """
                        )
                        try connection.execute(sql: "DELETE FROM item WHERE id = 7")
                        throw .execution("after three commits")
                    }
                } catch {}
            }
            let expected: [Changes] = [
                ["item": .rows([7: .inserted])], ["item": .rows([9: .inserted, 10: .inserted])], ["item": .rows([7: .deleted])],
            ]
            #expect(given == expected)
        }

        @Test(arguments: unreported, [false, true])
        func `what SQLite does not report by row is given as a change of the whole table`(
            change: (script: String, table: String),
            file: Bool
        ) async throws {
            let given = try await Self.changes(to: [change.table], file: file, change.script)
            let expected: [Changes] = [[change.table: .whole]]
            #expect(given == expected)
        }

        @Test(arguments: [false, true])
        func `a vacuum and a restored backup are changes of the whole table`(file: Bool) async throws {
            let source = try await Self.database(file: false)
            defer { source.close() }
            let given = try await Self.changes(to: ["plain"], file: file) { database throws(ISO.`9075`.`3`.Error) in
                try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.`3`.Error) in try connection.execute(sql: "VACUUM") }
                do throws(SQLite.Error) { try await source.backup(to: database) } catch { throw ISO.`9075`.`3`.Error(error) }
            }
            let expected: [Changes] = [["plain": .whole], ["plain": .whole]]
            #expect(given == expected)
        }

        @Test func `a table of an attached database is given as a change of the whole table`() async throws {
            let attached = try Scratch.path("attached.sqlite")
            let given = try await Self.changes(to: ["entry"], file: true) { database throws(ISO.`9075`.`3`.Error) in
                try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.`3`.Error) in
                    try connection.execute(script: "ATTACH DATABASE '\(attached.string)' AS other; CREATE TABLE other.entry (id INTEGER PRIMARY KEY)")
                }
                try await Self.write(database, "INSERT INTO other.entry VALUES (1)")
            }
            let expected: [Changes] = [["entry": .whole], ["entry": .whole]]
            #expect(given == expected)
        }

        @Test(arguments: [false, true])
        func `only the tables asked for are given, under the name they were asked by`(file: Bool) async throws {
            let given = try await Self.changes(to: ["ITEM"], file: file) { database throws(ISO.`9075`.`3`.Error) in
                try await Self.write(database, "INSERT INTO plain VALUES ('x'); DELETE FROM mark")
                try await Self.write(database, "INSERT INTO item VALUES (7, 'x')")
            }
            let expected: [Changes] = [["ITEM": .rows([7: .inserted])]]
            #expect(given == expected)
            let database = try await Self.database(file: file)
            for await _ in database.changes(to: []) { Issue.record("no table was asked for") }
        }

        @Test(arguments: [false, true])
        func `rows asked for while a transaction is open are given with its commit as a change of the whole table`(file: Bool) async throws {
            let database = try await Self.database(file: file)
            defer { database.close() }
            let changes = try await database.write(transaction: .opened) { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "INSERT INTO item VALUES (7, 'x')")
                return database.changes(to: ["item"])
            }
            try await Self.write(database, "INSERT INTO item VALUES (8, 'x')")
            var commits = changes.makeAsyncIterator()
            let expected: [Changes] = [["item": .whole], ["item": .rows([8: .inserted])]]
            for tables in expected {
                let commit = await commits.next()
                #expect(commit?.tables == tables)
            }
        }

        @Test func `the stream ends when the database is gone`() async throws {
            let changes = try await {
                let database = try await Self.database(file: false)
                let changes = database.changes(to: ["item"])
                try await Self.write(database, "INSERT INTO item VALUES (7, 'x')")
                return changes
            }()
            var given: [Changes] = []
            for await commit in changes { given.append(commit.tables) }
            let expected: [Changes] = [["item": .rows([7: .inserted])]]
            #expect(given == expected)
        }

        @Test(arguments: [false, true])
        func `following by table runs no statement more, and asking for rows stops when the asker does`(file: Bool) async throws {
            // SAFETY: the trace runs on the writer's thread inside a synchronous C callback, where an actor cannot be awaited.
            let ran = Mutex<[String]>([])
            var configuration = SQLite.Configuration()
            configuration.trace = { sql in ran.withLock { $0.append(sql) } }
            let database = try Scratch.database(file: file, configuration: configuration)
            defer { database.close() }
            try await Self.write(database, "CREATE TABLE item (id INTEGER PRIMARY KEY, name TEXT)")
            func traced(_ sql: String) async throws(ISO.`9075`.`3`.Error) -> [String] {
                ran.withLock { $0 = [] }
                try await database.write(transaction: .opened) { connection throws(ISO.`9075`.`3`.Error) in try connection.execute(sql: sql) }
                return ran.withLock { $0 }
            }
            let alone = ["BEGIN IMMEDIATE TRANSACTION", "INSERT INTO item (name) VALUES ('a')", "COMMIT TRANSACTION"]
            #expect(try await traced(alone[1]) == alone)
            let commits = database.commits(to: ["item"])
            #expect(try await traced(alone[1]) == alone)
            var changes: AsyncStream<SQLite.Commit>? = database.changes(to: ["item"])
            let asked = try await traced(alone[1])
            #expect(asked.count == alone.count + 1)
            changes = nil
            let after = try await traced("INSERT INTO item (name) VALUES ('b')")
            #expect(after.count == alone.count)
            withExtendedLifetime((commits, changes)) {}
        }
    }
#endif
