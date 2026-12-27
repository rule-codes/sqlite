#if SQL
    import Foundation
    import ISO_9075_3
    import Path
    import SQLite
    import SQLite_SQL
    import SQLite_Test_Support
    import Testing

    @Suite(.timeLimit(.minutes(1))) struct `Readonly Tests` {
        static func folder() throws -> URL {
            let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            return folder
        }

        static func restoredStore(in folder: URL) async throws -> String {
            let path = folder.appending(path: "store.sqlite").path(percentEncoded: false)
            do {
                let database = try SQLite.Database(path: try Path::Path(validating: path))
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try connection.execute(sql: "CREATE TABLE item (id INTEGER PRIMARY KEY)")
                    try connection.execute(sql: "INSERT INTO item (id) VALUES (1)")
                }
                database.close()
            }
            do { try FileManager.default.removeItem(atPath: path + "-shm") } catch {}
            do { try FileManager.default.removeItem(atPath: path + "-wal") } catch {}
            return path
        }

        static var readonly: SQLite.Configuration {
            var configuration = SQLite.Configuration()
            configuration.readonly = true
            return configuration
        }

        static func count(_ database: SQLite.Database) async throws -> Int? {
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try Int.row(connection, sql: "SELECT count(*) FROM item")
            }
        }

        static func insert(_ id: Int, into database: SQLite.Database) async throws(ISO.`9075`.`3`.Error) {
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "INSERT INTO item (id) VALUES (\(id))")
            }
        }

        @Suite(.timeLimit(.minutes(1))) struct Integration {}
    }

    extension `Readonly Tests`.Integration {
        @Test func `a restored store in WAL mode reads`() async throws {
            let path = try await `Readonly Tests`.restoredStore(in: `Readonly Tests`.folder())
            let database = try SQLite.Database(path: try Path::Path(validating: path), configuration: `Readonly Tests`.readonly)
            #expect(try await `Readonly Tests`.count(database) == 1)
        }

        @Test func `a read-only database refuses a write`() async throws {
            let path = try await `Readonly Tests`.restoredStore(in: `Readonly Tests`.folder())
            let database = try SQLite.Database(path: try Path::Path(validating: path), configuration: `Readonly Tests`.readonly)
            await #expect(throws: ISO.`9075`.`3`.Error.self) {
                try await `Readonly Tests`.insert(2, into: database)
            }
            #expect(try await `Readonly Tests`.count(database) == 1)
        }

        @Test func `a read-only database still refuses a write after a read`() async throws {
            let path = try await `Readonly Tests`.restoredStore(in: `Readonly Tests`.folder())
            let database = try SQLite.Database(path: try Path::Path(validating: path), configuration: `Readonly Tests`.readonly)
            let first = await #expect(throws: ISO.`9075`.`3`.Error.self) {
                try await `Readonly Tests`.insert(2, into: database)
            }
            #expect(first.flatMap(SQLite.Error.Code.init).map(SQLite.Error.Code.init(primary:)) == .readonly)
            #expect(try await `Readonly Tests`.count(database) == 1)
            let second = await #expect(throws: ISO.`9075`.`3`.Error.self) {
                try await `Readonly Tests`.insert(3, into: database)
            }
            #expect(second.flatMap(SQLite.Error.Code.init).map(SQLite.Error.Code.init(primary:)) == .readonly)
            #expect(try await `Readonly Tests`.count(database) == 1)
        }

        @Test func `a store with its shm file still opens read-only`() async throws {
            let path = try `Readonly Tests`.folder().appending(path: "live.sqlite").path(percentEncoded: false)
            let writer = try SQLite.Database(path: try Path::Path(validating: path))
            try await writer.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "CREATE TABLE item (id INTEGER PRIMARY KEY)")
            }
            #expect(FileManager.default.fileExists(atPath: path + "-shm"))
            let database = try SQLite.Database(path: try Path::Path(validating: path), configuration: `Readonly Tests`.readonly)
            #expect(try await `Readonly Tests`.count(database) == 0)
            await #expect(throws: ISO.`9075`.`3`.Error.self) {
                try await `Readonly Tests`.insert(2, into: database)
            }
        }

        @Test func `a read-only database that is closed leaves no log beside its file`() async throws {
            let path = try await `Readonly Tests`.restoredStore(in: `Readonly Tests`.folder())
            let database = try SQLite.Database(path: try Path::Path(validating: path), configuration: `Readonly Tests`.readonly)
            #expect(try await `Readonly Tests`.count(database) == 1)
            database.close()
            #expect(!FileManager.default.fileExists(atPath: path + "-wal"))
            #expect(!FileManager.default.fileExists(atPath: path + "-shm"))
        }

        @Test func `a read-only open creates nothing`() throws {
            let path = try `Readonly Tests`.folder().appending(path: "absent.sqlite").path(percentEncoded: false)
            #expect(throws: SQLite.Error.self) {
                _ = try SQLite.Database(path: try Path::Path(validating: path), configuration: `Readonly Tests`.readonly)
            }
            #expect(!FileManager.default.fileExists(atPath: path))
        }
    }
#endif
