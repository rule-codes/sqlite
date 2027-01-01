#if SQL
    import Cardinal
    import Foundation
    import ISO_9075_3
    import Path
    import SQLite
    import SQLite_SQL
    import SQLite_Test_Support
    import Standard_Library_Extensions_Test_Support
    import Testing

    private func size(_ path: Path::Path) throws(ISO.`9075`.`3`.Error) -> Int {
        do {
            return try FileManager.default.attributesOfItem(atPath: path.string)[.size] as? Int ?? 0
        } catch {
            throw .execution("no size of \(path.string): \(error)")
        }
    }

    private func fill(_ database: SQLite.Database) async throws(ISO.`9075`.`3`.Error) {
        let body = String(repeating: "y", count: 2_048)
        try await database.write { connection throws(ISO.`9075`.`3`.Error) in
            try connection.execute(sql: "CREATE TABLE entry (id INTEGER PRIMARY KEY, body TEXT)")
            for _ in 0..<100 { try connection.execute(sql: "INSERT INTO entry (body) VALUES (?)", arguments: body) }
        }
    }

    @Suite(.hang) struct `Configuration Tests` {
        @Suite struct Integration {}
    }

    extension `Configuration Tests`.Integration {
        @Test func `every connection has the cache and the memory mapping that were asked for`() async throws {
            var configuration = SQLite.Configuration()
            configuration.cache = .pages(321)
            configuration.mapping = 1_048_576
            let database = try SQLite.Database(path: Scratch.path(), configuration: configuration)
            defer { database.close() }
            let writer = try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                [try Int.row(connection, sql: "PRAGMA cache_size"), try Int.row(connection, sql: "PRAGMA mmap_size")]
            }
            let reader = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                [try Int.row(connection, sql: "PRAGMA cache_size"), try Int.row(connection, sql: "PRAGMA mmap_size")]
            }
            let direct = try synchronous(database)
            #expect(writer == [321, 1 << 20])
            #expect(reader == [321, 1 << 20])
            #expect(direct == [321, 1 << 20])
        }

        private func synchronous(_ database: SQLite.Database) throws -> [Int?] {
            try database.read { connection throws(ISO.`9075`.`3`.Error) in
                [try Int.row(connection, sql: "PRAGMA cache_size"), try Int.row(connection, sql: "PRAGMA mmap_size")]
            }
        }

        @Test func `a cache in kibibytes is SQLite's negative size`() async throws {
            var configuration = SQLite.Configuration()
            configuration.cache = .kibibytes(512)
            for database in [try SQLite.Database(configuration: configuration), try SQLite.Database(path: Scratch.path(), configuration: configuration)] {
                let cache = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    try Int.row(connection, sql: "PRAGMA cache_size")
                }
                #expect(cache == -512)
                database.close()
            }
        }

        @Test func `an automatic checkpoint is set on the connection that writes`() async throws {
            for pages in [0, 7] {
                var configuration = SQLite.Configuration()
                configuration.checkpoint = .automatic(pages: pages)
                let database = try SQLite.Database(path: Scratch.path(), configuration: configuration)
                let set = try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try Int.row(connection, sql: "PRAGMA wal_autocheckpoint")
                }
                #expect(set == pages)
                database.close()
            }
        }
    }

    extension `Configuration Tests`.Integration {
        @Test func `the log is copied back beside the writer after a write that fills it`() async throws {
            var never = SQLite.Configuration()
            never.checkpoint = .automatic(pages: 0)
            var beside = SQLite.Configuration()
            beside.checkpoint = .concurrent(pages: 10, limit: 1_000_000)
            let (kept, copied) = (try Scratch.path(), try Scratch.path())
            let (keeping, copying) = (
                try SQLite.Database(path: kept, configuration: never), try SQLite.Database(path: copied, configuration: beside)
            )
            try await fill(keeping)
            try await fill(copying)
            await copying.settled()
            #expect(try size(kept) <= 8_192)
            #expect(try size(copied) >= 200_000)
            keeping.close()
            copying.close()
            #expect(!FileManager.default.fileExists(atPath: copied.string + "-wal"))
            #expect(!FileManager.default.fileExists(atPath: copied.string + "-shm"))
        }

        @Test func `a log that starts anew is copied back once it fills again, before it is as long as it was`() async throws {
            var configuration = SQLite.Configuration()
            configuration.checkpoint = .concurrent(pages: 10, limit: 1_000_000)
            let path = try Scratch.path()
            let database = try SQLite.Database(path: path, configuration: configuration)
            defer { database.close() }
            try await fill(database)
            await database.settled()
            let first = try size(path)
            let body = String(repeating: "z", count: 2_048)
            for count in [1, 40] {
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    for _ in 0..<count { try connection.execute(sql: "INSERT INTO entry (body) VALUES (?)", arguments: body) }
                }
            }
            await database.settled()
            #expect(try size(path) >= first + 60_000)
        }

        @Test func `the log of an attached database is copied back by the write that fills it`() async throws {
            var configuration = SQLite.Configuration()
            configuration.checkpoint = .concurrent(pages: 10, limit: 1_000_000)
            let (path, attached) = (try Scratch.path(), try Scratch.path("attached.sqlite"))
            let database = try SQLite.Database(path: path, configuration: configuration)
            defer { database.close() }
            try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(script: "ATTACH DATABASE '\(attached.string)' AS other; PRAGMA other.journal_mode = WAL")
            }
            let body = String(repeating: "y", count: 2_048)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "CREATE TABLE other.entry (id INTEGER PRIMARY KEY, body TEXT)")
                for _ in 0..<100 { try connection.execute(sql: "INSERT INTO other.entry (body) VALUES (?)", arguments: body) }
            }
            await database.settled()
            #expect(try size(attached) >= 200_000)
            #expect(try size(path) <= 8_192)
        }

        @Test func `at the limit the write that commits copies the log back`() async throws {
            var configuration = SQLite.Configuration()
            configuration.checkpoint = .concurrent(pages: 10, limit: 10)
            let path = try Scratch.path()
            let database = try SQLite.Database(path: path, configuration: configuration)
            defer { database.close() }
            try await fill(database)
            #expect(try size(path) >= 200_000)
        }

        @Test func `a database in memory and one that is read-only take a checkpoint policy and ignore it`() async throws {
            var configuration = SQLite.Configuration()
            configuration.checkpoint = .concurrent(pages: 1, limit: 1)
            let memory = try SQLite.Database(configuration: configuration)
            try await fill(memory)
            memory.close()
            let path = try Scratch.path()
            let made = try SQLite.Database(path: path)
            try await fill(made)
            made.close()
            configuration.readonly = true
            let readonly = try SQLite.Database(path: path, configuration: configuration)
            let count = try await readonly.read { connection throws(ISO.`9075`.`3`.Error) in
                try Int.row(connection, sql: "SELECT COUNT(*) FROM entry")
            }
            #expect(count == 100)
            readonly.close()
        }
    }
#endif
