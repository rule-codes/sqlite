#if SQL && Dependencies
    import Dependency
    import Foundation
    import Path
    import SQLite
    import SQLite_Dependency
    import SQLite_SQL
    import Testing

    @Suite(.timeLimit(.minutes(5)))
    struct `Dependency Tests` {
        @Test
        func `a wired database is the one read back`() throws {
            let path = NSTemporaryDirectory() + "defaultDatabase-\(UInt64.random(in: 0 ... .max)).sqlite"
            let wired = try SQLite.Database(path: try Path::Path(validating: path))
            withDependencies {
                $0.defaultDatabase = wired
            } operation: {
                @Dependency(\.defaultDatabase) var database
                #expect(database?.path?.string == path)
            }
        }

        @Test
        func `no database is read back where none is set`() {
            withDependencies {
                $0.context = .test
            } operation: {
                @Dependency(\.defaultDatabase) var database
                if database != nil { Issue.record("a database stands where none is set") }
            }
        }
    }
#endif
