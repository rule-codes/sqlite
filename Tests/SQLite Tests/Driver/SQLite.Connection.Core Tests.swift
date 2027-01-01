#if SQL
    import Byte
    import Cardinal
    import Foundation
    import Path
    import IETF_RFC_9562
    import ISO_9075_2
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import SQLite_Test_Support
    import Standard_Library_Extensions_Test_Support
    import Testing
    import Time

    @DatabaseFunction
    private func presence(_ number: Int?) -> String {
        number == nil ? "none" : "some"
    }

    private struct Greedy: SQLite.Function.Scalar {
        typealias Input = ()
        typealias Output = String

        let name = "greedy"
        let argumentCount: Int? = nil
        let isDeterministic = true

        func invoke(_ arguments: inout some SQL.Query.Decoder) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
            do throws(SQL.Query.Decoding.Error) {
                _ = try arguments.decode(Double.self)
                return .text("read")
            } catch {
                return .text("\(error)")
            }
        }
    }

    private struct Refusing: SQLite.Function.Scalar {
        typealias Input = ()
        typealias Output = Int

        let name = "instr"
        let argumentCount: Int? = 2
        let isDeterministic = true

        func invoke(_: inout some SQL.Query.Decoder) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
            throw ISO.`9075`.`2`.Value.Failure("refused")
        }
    }

    @Suite(.hang) struct `SQLite.Connection.Core Tests` {
        typealias Value = ISO.`9075`.`2`.Value
        typealias Rendering = ISO.`9075`.`2`.Rendering

        private static func items(
            _ configuration: SQLite.Configuration = SQLite.Configuration()
        ) async throws(ISO.`9075`.`3`.Error) -> SQLite.Database {
            let database = try Scratch.database(configuration: configuration)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(script: "CREATE TABLE item (id INTEGER PRIMARY KEY, name TEXT)")
            }
            return database
        }

        @Test(arguments: [Duration.seconds(Int64.max), .seconds(-1), .seconds(Int64.min), .zero])
        func `a database opens with any busy timeout`(timeout: Duration) async throws {
            var configuration = SQLite.Configuration()
            configuration.busyTimeout = timeout
            let database = try await Self.items(configuration)
            #expect(try await database.read { connection throws(ISO.`9075`.`3`.Error) in try Int.row(connection, sql: "SELECT 7") } == 7)
        }

        @Test func `a script may end in space and comments, and an empty statement changes nothing`() async throws {
            let database = try await Self.items()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(script: "INSERT INTO item (name) VALUES ('a'); -- the end\n  ")
                try connection.execute(script: " \n")
                #expect(try connection.fetchAll(Rendering(sql: "", values: [])) { _ in 1 }.isEmpty)
                #expect(try Int.row(connection, sql: "SELECT count(*) FROM item") == 1)
            }
        }

        @Test func `each value is bound as its storage class`() async throws {
            let values: [(Value, String)] = [
                (.null, "null"), (.bool(true), "integer"), (.int(-1), "integer"), (.double(0.5), "real"), (.text("a"), "text"),
                (.decimal("1.10"), "text"), (.timestamp(Time.Instant(secondsSinceUnixEpoch: 0)), "text"), (.json([]), "text"),
                (.uuid(try IETF.RFC.`9562`.UUID("a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11")), "text"), (.blob([]), "blob"),
                (.blob([Byte(bitPattern: 1)]), "blob"),
            ]
            let database = try await Self.items()
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                for (value, kind) in values {
                    let found = try connection.fetchOne(Rendering(sql: "SELECT typeof(?)", values: [value])) { row throws(ISO.`9075`.`3`.Error) in
                        try row.value(at: 0)
                    }
                    #expect(found == .text(kind), "\(value)")
                }
            }
        }

        @Test(arguments: [
            Value.array([.int(1)], of: .int), .invalid(ISO.`9075`.`2`.Value.Failure("no value")),
            .timestamp(Time.Instant(secondsSinceUnixEpoch: .max)),
        ])
        func `a value that SQLite cannot hold is refused, and the connection goes on`(value: Value) async throws {
            let database = try await Self.items()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                #expect(throws: ISO.`9075`.`3`.Error.self) {
                    try connection.execute(Rendering(sql: "INSERT INTO item (name) VALUES (?)", values: [value]))
                }
                #expect(try Int.row(connection, sql: "SELECT count(*) FROM item") == 0)
            }
        }

        @Test func `an empty blob is read as a blob of no bytes, and columns keep their names`() async throws {
            let database = try await Self.items()
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                let rows = try connection.fetchAll(Rendering(sql: "SELECT x'' AS a, 2 AS b UNION ALL SELECT x'01', 3", values: [])) { row throws(ISO.`9075`.`3`.Error) in
                    (row.columns, try row.value(at: 0))
                }
                #expect(rows.map(\.0) == [["a", "b"], ["a", "b"]])
                #expect(rows.map(\.1) == [.blob([]), .blob([Byte(bitPattern: 1)])])
            }
        }

        @Test func `a statement after the task is cancelled is refused, and its write is undone`() async throws {
            let database = try await Self.items()
            let error = await Task {
                await #expect(throws: ISO.`9075`.`3`.Error.self) {
                    try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                        try connection.execute(sql: "INSERT INTO item (name) VALUES (?)", arguments: "a")
                        unsafe withUnsafeCurrentTask { unsafe $0?.cancel() }
                        try connection.execute(sql: "INSERT INTO item (name) VALUES (?)", arguments: "b")
                    }
                }
            }.value
            #expect(error.flatMap(SQLite.Error.Code.init) == .interrupt)
            #expect(try await database.read { connection throws(ISO.`9075`.`3`.Error) in try Int.row(connection, sql: "SELECT count(*) FROM item") } == 0)
        }

        @Test func `a function tells a null argument from one that is not there`() async throws {
            var configuration = SQLite.Configuration()
            configuration.prepare { connection throws(ISO.`9075`.`3`.Error) in
                connection.add(function: $presence)
                connection.add(function: Greedy())
            }
            let database = try Scratch.database(configuration: configuration)
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                #expect(try String.row(connection, sql: #"SELECT "presence"(NULL) || "presence"(1)"#) == "nonesome")
                #expect(try String.row(connection, sql: "SELECT greedy(1.5)") == "read")
                #expect(try String.row(connection, sql: "SELECT greedy(2)") == "read")
                #expect(try String.row(connection, sql: "SELECT greedy(NULL)") == "read")
                #expect(try String.row(connection, sql: "SELECT greedy()") == "\(SQL.Query.Decoding.Error.missingRequiredColumn)")
            }
        }

        @Test func `a row written while a read is open is given once the read ends`() async throws {
            let database = try await Self.items()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(script: "INSERT INTO item VALUES (1, 'a'), (2, 'b')")
            }
            let changes = database.changes(to: ["item"])
            try await database.write(transaction: .opened) { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.fetchAll(Rendering(sql: "SELECT id FROM item WHERE id < 3", values: [])) { row throws(ISO.`9075`.`3`.Error) in
                    guard case .int(let id) = try row.value(at: 0) else { return }
                    try connection.execute(sql: "INSERT INTO item VALUES (?, 'c')", arguments: Int(id) + 10)
                }
            }
            var given: [Int64: SQLite.Commit.Row] = [:]
            for await commit in changes {
                if case .rows(let rows)? = commit.tables["item"] { given.merge(rows) { $1 } }
                if given.count == 2 { break }
            }
            #expect(given == [11: .inserted, 12: .inserted])
        }

        @Test func `a change is given as one of the whole table where the schema cannot be searched`() async throws {
            var configuration = SQLite.Configuration()
            configuration.prepare { connection throws(ISO.`9075`.`3`.Error) in connection.add(function: Refusing()) }
            let database = try await Self.items(configuration)
            var changes = database.changes(to: ["item"]).makeAsyncIterator()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(script: "INSERT INTO item VALUES (1, 'a')")
            }
            #expect(await changes.next()?.tables == ["item": .whole])
        }

        @Test func `savepoints within savepoints give what was released and not what was undone`() async throws {
            let database = try await Self.items()
            var changes = database.changes(to: ["item"]).makeAsyncIterator()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(
                    script: """
                        INSERT INTO item VALUES (1, 'a');
                        SAVEPOINT a; INSERT INTO item VALUES (2, 'b');
                        SAVEPOINT b; INSERT INTO item VALUES (3, 'c'); DELETE FROM item WHERE id = 1;
                        SAVEPOINT c; INSERT INTO item VALUES (4, 'd'); ROLLBACK TO c; INSERT INTO item VALUES (5, 'e');
                        RELEASE a;
                        SAVEPOINT ""; INSERT INTO item VALUES (6, 'f'); ROLLBACK TO ""; RELEASE "";
                        UPDATE item SET name = 'g' WHERE id = 5;
                        """
                )
            }
            #expect(await changes.next()?.tables == ["item": .rows([2: .inserted, 3: .inserted, 5: .inserted])])
        }

        private static let library = """
            CREATE TABLE source (id INTEGER PRIMARY KEY, name TEXT);
            CREATE TABLE tag (id INTEGER PRIMARY KEY, name TEXT UNIQUE);
            CREATE TABLE child (id INTEGER PRIMARY KEY, source INTEGER REFERENCES source (id) DEFERRABLE INITIALLY DEFERRED);
            INSERT INTO tag VALUES (1, 'a'), (2, 'b');
            """

        private static func library(file: Bool = false) async throws(ISO.`9075`.`3`.Error) -> SQLite.Database {
            let database = try Scratch.database(file: file)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in try connection.execute(script: Self.library) }
            return database
        }

        private static func write(_ database: SQLite.Database, _ script: String) async throws(ISO.`9075`.`3`.Error) {
            try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.`3`.Error) in try connection.execute(script: script) }
        }

        @Test func `a statement that ran before gives a replaced row's table as a whole once it is followed`() async throws {
            let database = try await Self.library()
            let replace = Rendering(sql: "INSERT OR REPLACE INTO tag VALUES (?, ?)", values: [.int(9), .text("a")])
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in _ = try connection.execute(replace) }
            var changes = database.changes(to: ["tag"]).makeAsyncIterator()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in _ = try connection.execute(replace) }
            #expect(await changes.next()?.tables == ["tag": .whole])
        }

        @Test func `a statement that is compiled again for a new trigger gives what the trigger changes, then and later`() async throws {
            let database = try await Self.library()
            var changes = database.changes(to: ["tag"]).makeAsyncIterator()
            let insert = Rendering(sql: "INSERT INTO source (name) VALUES (?)", values: [.text("b")])
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in _ = try connection.execute(insert) }
            try await Self.write(
                database,
                "CREATE TRIGGER copy AFTER INSERT ON source BEGIN INSERT OR REPLACE INTO tag (name) VALUES (new.name); END"
            )
            #expect(await changes.next()?.tables == ["tag": .whole])
            for _ in 1...2 {
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in _ = try connection.execute(insert) }
                #expect(await changes.next()?.tables == ["tag": .whole])
            }
        }

        @Test func `only a pragma that is given a value counts as a change of everything`() async throws {
            let database = try await Self.library()
            var changes = database.changes(to: ["tag", "child"]).makeAsyncIterator()
            try await Self.write(database, "BEGIN; PRAGMA user_version; INSERT INTO child VALUES (1, NULL); COMMIT")
            #expect(await changes.next()?.tables == ["child": .rows([1: .inserted])])
            try await Self.write(database, "BEGIN; PRAGMA user_version = 5; INSERT INTO child VALUES (2, NULL); COMMIT")
            #expect(await changes.next()?.tables == ["tag": .whole, "child": .whole])
        }

        @Test func `a transaction undone within a write leaves nothing for the one after it`() async throws {
            let database = try await Self.library()
            var changes = database.changes(to: ["tag", "source"]).makeAsyncIterator()
            try await Self.write(
                database,
                "BEGIN; INSERT INTO source VALUES (1, 'x'); SAVEPOINT a; DELETE FROM tag; ROLLBACK; BEGIN; INSERT INTO tag VALUES (3, 'c'); COMMIT"
            )
            #expect(await changes.next()?.tables == ["tag": .rows([3: .inserted])])
        }

        @Test func `a transaction refused while a statement gives its rows leaves those rows counted`() async throws {
            let database = try await Self.library()
            var changes = database.changes(to: ["source"]).makeAsyncIterator()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.fetchAll(Rendering(sql: "INSERT INTO source VALUES (1, 'x') RETURNING id", values: [])) { _ throws(ISO.`9075`.`3`.Error) in
                    let error = #expect(throws: ISO.`9075`.`3`.Failure<Never>.self) { try connection.transaction { .commit } }
                    if case .database? = error {} else { Issue.record("a transaction began inside a transaction") }
                }
            }
            #expect(await changes.next()?.tables == ["source": .rows([1: .inserted])])
        }

        @Test func `a transaction that cannot commit is undone, and the connection goes on`() async throws {
            let database = try await Self.library()
            try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.`3`.Error) in
                #expect(throws: ISO.`9075`.`3`.Failure<ISO.`9075`.`3`.Error>.self) {
                    try connection.transaction { () throws(ISO.`9075`.`3`.Error) in
                        try connection.execute(script: "INSERT INTO child VALUES (1, 99)")
                        return .commit
                    }
                }
                let inside = connection.isInsideTransaction
                #expect(!inside)
                #expect(try Int.row(connection, sql: "SELECT count(*) FROM child") == 0)
                try connection.execute(script: "INSERT INTO child VALUES (2, NULL)")
            }
        }

        @Test func `values that are not given again are null, and blanks may follow a statement`() async throws {
            let database = try await Self.library()
            let kinds = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                var kinds: [Value] = []
                for values: [Value] in [[.int(1)], []] {
                    let query = Rendering(sql: "SELECT typeof(?);\t\r\n ;", values: values)
                    kinds += try connection.fetchAll(query) { row throws(ISO.`9075`.`3`.Error) in try row.value(at: 0) }
                }
                return kinds
            }
            #expect(kinds == [.text("integer"), .text("null")])
            await #expect(throws: ISO.`9075`.`3`.Error.self) {
                try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    try connection.fetchAll(Rendering(sql: "SELECT 1; !", values: [])) { _ throws(ISO.`9075`.`3`.Error) in 1 }
                }
            }
        }

        @Test func `a file that kept no log is read before anything is written to it`() async throws {
            let path = try Scratch.path()
            let copied = try Scratch.path("copy.sqlite")
            let first = try Scratch.database(at: path)
            try await first.write { connection throws(ISO.`9075`.`3`.Error) in try connection.execute(script: Self.library) }
            try await first.vacuum(into: copied)
            first.close()
            let copy = try Scratch.database(at: copied)
            defer { copy.close() }
            #expect(FileManager.default.fileExists(atPath: copied.string + "-wal"))
            #expect(try await copy.read { connection throws(ISO.`9075`.`3`.Error) in try Int.row(connection, sql: "SELECT count(*) FROM tag") } == 2)
        }

        @Test func `a backup from or into a database that is closed is refused`() async throws {
            let (open, closed) = (try await Self.library(), try await Self.library())
            closed.close()
            await #expect(throws: (any Swift.Error).self) { try await open.backup(to: closed) }
            await #expect(throws: (any Swift.Error).self) { try await closed.backup(to: open) }
            #expect(try await open.read { connection throws(ISO.`9075`.`3`.Error) in try Int.row(connection, sql: "SELECT count(*) FROM tag") } == 2)
        }

        @Test func `a backup into a file that another connection writes says that it is busy`() async throws {
            let path = try Scratch.path()
            let source = try await Self.library()
            let holder = try Scratch.database(at: path)
            var configuration = SQLite.Configuration()
            configuration.busyTimeout = .zero
            let destination = try Scratch.database(at: path, configuration: configuration)
            defer {
                destination.close()
                holder.close()
            }
            let (locked, signal) = AsyncStream<Void>.makeStream()
            var held = locked.makeAsyncIterator()
            let over = DispatchSemaphore(value: 0)
            let holding = Thread {
                do throws(ISO.`9075`.`3`.Failure<ISO.`9075`.`3`.Error>) {
                    try holder.write(onCaller: { connection throws(ISO.`9075`.`3`.Error) in
                        try connection.execute(script: "CREATE TABLE held (id INTEGER)")
                        signal.yield()
                        over.wait()
                    })
                } catch {
                    Issue.record(error)
                }
                signal.finish()
            }
            holding.start()
            _ = await held.next()
            let error = await #expect(throws: SQLite.Error.self) { try await source.backup(to: destination) }
            over.signal()
            _ = await held.next()
            #expect(error?.code == .busy)
        }

        @Test func `a savepoint undone twice leaves nothing of what was written after either`() async throws {
            let database = try await Self.library()
            var changes = database.changes(to: ["tag", "source"]).makeAsyncIterator()
            try await Self.write(
                database,
                """
                BEGIN; INSERT INTO source VALUES (1, 'x'); SAVEPOINT a; DELETE FROM tag; ROLLBACK TO a;
                DELETE FROM tag; ROLLBACK TO a; COMMIT
                """
            )
            #expect(await changes.next()?.tables == ["source": .rows([1: .inserted])])
        }

        @Test func `a change of schema that is undone is not given`() async throws {
            let database = try await Self.library()
            var changes = database.changes(to: ["tag", "source"]).makeAsyncIterator()
            try await Self.write(database, "BEGIN; CREATE TABLE other (id INTEGER); ROLLBACK")
            try await Self.write(database, "BEGIN; INSERT INTO source VALUES (1, 'x'); COMMIT")
            #expect(await changes.next()?.tables == ["source": .rows([1: .inserted])])
        }

        @Test func `a null for a parameter that is not there is refused`() async throws {
            let database = try await Self.library()
            await #expect(throws: ISO.`9075`.`3`.Error.self) {
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    _ = try connection.execute(Rendering(sql: "DELETE FROM tag", values: [.null]))
                }
            }
        }

        @Test func `an empty text and an empty blob are not null`() async throws {
            let database = try await Self.library()
            let row = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try connection.fetchOne(Rendering(sql: "SELECT '', x'', NULL", values: [])) { row throws(ISO.`9075`.`3`.Error) in
                    [try row.value(at: 0), try row.value(at: 1), try row.value(at: 2)]
                }
            }
            #expect(row == [.text(""), .blob([]), .null])
        }

        @Test func `a database that is told not to hold foreign keys takes a row that refers to none`() async throws {
            var configuration = SQLite.Configuration()
            configuration.foreignKeysEnabled = false
            let database = try Scratch.database(configuration: configuration)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(script: Self.library + "INSERT INTO child VALUES (1, 99);")
                #expect(try Int.row(connection, sql: "PRAGMA foreign_keys") == 0)
            }
        }
    }
#endif
