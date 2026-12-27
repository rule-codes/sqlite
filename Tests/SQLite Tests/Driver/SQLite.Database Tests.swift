#if SQL
    import Dispatch
    import Foundation
    import ISO_9075_11
    import ISO_9075_2
    import ISO_9075_3
    import Path
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import SQLite_Test_Support
    import Testing

    private struct Refused: Swift.Error, Equatable {}

    @Suite(.timeLimit(.minutes(1))) struct `SQLite.Database Tests` {
        @Test func `the schema gives each column with its kind, and no kind for a type it does not know`() async throws {
            let database = try Scratch.database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(
                    script: """
                        CREATE TABLE sample (
                            id INTEGER PRIMARY KEY, a BOOLEAN NOT NULL, b uuid, c TIMESTAMP, d DATETIME, e JSONB, f NUMERIC(5, 2), g DECIMAL,
                            h BIGINT, i VARCHAR(10), j CLOB, k TEXT, l BLOB, m, n REAL, o FLOAT, p DOUBLE PRECISION, q SHAPE
                        );
                        """
                )
            }
            let schema = try await database.schema()
            typealias Column = ISO.`9075`.`11`.Schema.Column
            typealias Kind = ISO.`9075`.`2`.Value.Kind
            let kinds: [(String, Kind?)] = [
                ("b", .uuid), ("c", .timestamp), ("d", .timestamp), ("e", .json), ("f", .decimal), ("g", .decimal), ("h", .int), ("i", .text),
                ("j", .text), ("k", .text), ("l", .blob), ("m", .blob), ("n", .double), ("o", .double), ("p", .double), ("q", nil),
            ]
            let columns =
                [Column(name: "id", kind: .int, nullable: false), Column(name: "a", kind: .bool, nullable: false)]
                + kinds.map { Column(name: $0.0, kind: $0.1, nullable: true) }
            #expect(schema == ISO.`9075`.`11`.Schema(columns: columns.map { (table: "sample", column: $0) }))
        }

        @Test(arguments: [true, false])
        func `a synchronous read gives its body's own typed error back`(file: Bool) throws {
            let database = try Scratch.database(file: file)
            #expect(throws: ISO.`9075`.`3`.Failure<Refused>.body(Refused())) {
                try database.read { (_: borrowing SQLite.Connection) throws(Refused) in throw Refused() }
            }
        }

        @Test(arguments: [true, false])
        func `a vacuum of a closed database is refused as misuse`(file: Bool) async throws {
            let database = try Scratch.database(file: file)
            let path = try Scratch.path()
            database.close()
            let error = await #expect(throws: SQLite.Error.self) { try await database.vacuum(into: path) }
            #expect(error?.code == .misuse)
        }

        @Test(
            arguments: [
                (.decoding("no such field"), .mismatch, "no such field"),
                (.binding(ISO.`9075`.`2`.Value.Failure("no such value")), .mismatch, "no such value"),
                (.connection("no such host"), .error, "no such host"),
                (.diagnostic(ISO.`9075`.`3`.Diagnostic(state: .generalError, message: "no code")), .error, "no code"),
            ] as [(ISO.`9075`.`3`.Error, SQLite.Error.Code, String)]
        )
        func `a preparation that throws fails the opening with its error`(thrown: ISO.`9075`.`3`.Error, code: SQLite.Error.Code, message: String) {
            var configuration = SQLite.Configuration()
            configuration.prepare { _ throws(ISO.`9075`.`3`.Error) in throw thrown }
            let error = #expect(throws: SQLite.Error.self) { try SQLite.Database(configuration: configuration) }
            #expect(error?.code == code)
            #expect(error?.message?.contains(message) == true)
        }

        @Test func `a read-only database over a file that is none opens, and its first read says so`() async throws {
            let path = try Scratch.path()
            try Data(String(repeating: "no database ", count: 100).utf8).write(to: URL(filePath: path.string))
            var configuration = SQLite.Configuration()
            configuration.readonly = true
            let database = try SQLite.Database(path: path, configuration: configuration)
            let error = await #expect(throws: ISO.`9075`.`3`.Error.self) {
                try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    _ = try Int.row(connection, sql: "SELECT count(*) FROM sqlite_master")
                }
            }
            #expect(error.flatMap(SQLite.Error.Code.init) == SQLite.Error.Code(rawValue: 26))
        }

        @Test func `an opening tells of the commits of its database`() async throws {
            let database = try Scratch.database()
            let opening = SQLite.Database.Opening { () throws(ISO.`9075`.`3`.Error) in database }
            var commits = opening.commits(to: ["item"]).makeAsyncIterator()
            let writing = Task {
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try connection.execute(sql: "CREATE TABLE item (id INTEGER PRIMARY KEY)")
                }
                while !Task.isCancelled {
                    try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                        try connection.execute(sql: "INSERT INTO item DEFAULT VALUES")
                    }
                }
            }
            #expect(await commits.next() != nil)
            writing.cancel()
            _ = await writing.result
        }

        @Test @MainActor func `a reader is made for each read at once, up to the number asked for, and then shared`() async throws {
            for (readers, expected) in [(0, 1), (2, 2), (3, 3)] as [(Cardinal, Int)] {
                var configuration = SQLite.Configuration()
                configuration.readers = readers
                let database = try Scratch.database(file: true, configuration: configuration)
                #expect(try await Self.threads(of: database, atOnce: 3) == expected)
                #expect(try await Self.threads(of: database, atOnce: 1) == 1)
                database.close()
            }
        }

        @MainActor private static func threads(of database: SQLite.Database, atOnce count: Int) async throws -> Int {
            let open = (0..<count).map { _ in
                Task.immediate { @MainActor in
                    try await database.read { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in
                        ObjectIdentifier(Thread.current)
                    }
                }
            }
            var threads: Set<ObjectIdentifier> = []
            for read in open { threads.insert(try await read.value) }
            return threads.count
        }

        @Test @MainActor func `a wait for the log to be copied back ends once the copy that runs has`() async throws {
            var configuration = SQLite.Configuration()
            configuration.checkpoint = .concurrent(pages: 1, limit: 1_000_000)
            let database = try Scratch.database(file: true, configuration: configuration)
            defer { database.close() }
            let release = DispatchSemaphore(value: 0)
            let (entered, signal) = AsyncStream<Void>.makeStream()
            let writing = Task.detached {
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try connection.execute(sql: "CREATE TABLE item (id INTEGER PRIMARY KEY)")
                    signal.yield()
                    release.wait()
                }
            }
            for await _ in entered { break }
            let settling = Task.immediate { @MainActor in await database.settled() }
            release.signal()
            try await writing.value
            await settling.value
            let path = try #require(database.path)
            let size = try FileManager.default.attributesOfItem(atPath: path.string)[.size] as? Int
            #expect(try #require(size) >= 8_192)
        }
    }
#endif
