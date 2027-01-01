#if SQL
    import Path
    import SQLite
    import SQLite_SQL
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang) struct `Path Tests` {
        @Suite struct Integration {}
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
