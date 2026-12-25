#if SQL
    import Path
    import SQLite
    import SQLite_SQL
    import Testing

    @Suite(.timeLimit(.minutes(1))) struct `Path Tests` {
        @Suite(.timeLimit(.minutes(1))) struct Integration {}
    }

    extension `Path Tests`.Integration {
        @Test func `no path opens in memory`() throws {
            let path: Path::Path? = nil
            let database = try SQLite.Database(path: path)
            defer { database.close() }
            #expect(database.path == nil)
        }

        @Test func `a path opens the database at that path`() throws {
            let path: Path::Path? = try Scratch.path()
            let database = try SQLite.Database(path: path)
            defer { database.close() }
            #expect(database.path == path)
        }
    }
#endif
