#if SQL && Dependencies
    import Dependency
    import Foundation
    import ISO_9075_3
    import Path
    import SQLite
    import SQLite_Dependency
    import SQLite_SQL
    import Testing

    @Suite(.timeLimit(.minutes(5)))
    struct `Dependency Tests` {
        @Test
        func `a wired database is the one read back`() async throws {
            let path = NSTemporaryDirectory() + "defaultDatabase-\(UInt64.random(in: 0 ... .max)).sqlite"
            let wired = try SQLite.Database(path: try Path::Path(validating: path))
            let database = withDependencies {
                $0.defaultDatabase = SQLite.Database.Opening(wired)
            } operation: {
                @Dependency(\.defaultDatabase) var database
                return database
            }
            #expect(try await database.database.path?.string == path)
        }

        @Test
        func `without a default every read and write throws how to set one`() async {
            let database = withDependencies {
                $0.context = .test
            } operation: {
                @Dependency(\.defaultDatabase) var database
                return database
            }
            let missing = ISO.`9075`.`3`.Error.connection(
                "No default database is set. Set Dependency.Values.defaultDatabase, for example with prepareDependencies at launch or withDependencies in a test, or pass database: explicitly."
            )
            #expect(throws: missing) { try readNow(database) }
            await #expect(throws: missing) { try await database.read { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in 1 } }
            await #expect(throws: missing) { try await database.write { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in 1 } }
            await #expect(throws: missing) { try await database.write(transaction: .omitted) { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in 1 } }
            await #expect(throws: missing) { try await database.withRollback { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in 1 } }
            await #expect(throws: missing) { try await database.database }
            let altering = await #expect(throws: ISO.`9075`.`3`.Failure<ISO.`9075`.`3`.Error>.self) {
                try await database.alter { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in 1 }
            }
            #expect(altering?.error == missing)
        }
    }

    private func readNow(_ database: SQLite.Database.Opening) throws(ISO.`9075`.`3`.Error) -> Int {
        try database.read { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in 1 }
    }
#endif
