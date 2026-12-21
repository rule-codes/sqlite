#if CloudKit
    #if canImport(CloudKit)
        import ISO_9075_Call_Level_Interface
        import Path
        package import SQLite
        package import SQLite_SQL

        package struct UserDatabase: Sendable {
            package let database: SQLite.Database

            package init(database: SQLite.Database) {
                self.database = database
            }
        }

        extension UserDatabase {

            var path: String {
                database.path?.string ?? ""
            }

            package func write<T: Sendable, Thrown>(
                _ updates: @Sendable (borrowing SQLite.Connection) throws(Thrown) -> T
            ) async throws(SQLite.Sync.Engine.Error) -> T {
                try await write(transaction: .opened, updates)
            }

            package func write<T: Sendable, Thrown>(
                transaction: SQLite.Database.Transaction,
                _ updates: @Sendable (borrowing SQLite.Connection) throws(Thrown) -> T
            ) async throws(SQLite.Sync.Engine.Error) -> T {
                let result: Result<T, SQLite.Sync.Engine.Error> = await $_isSynchronizingChanges.withValue(true) {
                    do throws(ISO.`9075`.Failure<Thrown>) {
                        return .success(try await database.write(transaction: transaction) { (connection: borrowing SQLite.Connection) throws(Thrown) -> T in try updates(connection) })
                    } catch {
                        return .failure(SQLite.Sync.Engine.Error(failure: error))
                    }
                }
                return try result.get()
            }

            package func read<T: Sendable, Thrown>(
                _ updates: @Sendable (borrowing SQLite.Connection) throws(Thrown) -> T
            ) async throws(SQLite.Sync.Engine.Error) -> T {
                do throws(ISO.`9075`.Failure<Thrown>) {
                    return try await database.read { (connection: borrowing SQLite.Connection) throws(Thrown) -> T in try updates(connection) }
                } catch {
                    throw SQLite.Sync.Engine.Error(failure: error)
                }
            }

            @_disfavoredOverload
            package func read<T: Sendable, Thrown>(
                _ updates: @Sendable (borrowing SQLite.Connection) throws(Thrown) -> T
            ) throws(SQLite.Sync.Engine.Error) -> T {
                do throws(ISO.`9075`.Failure<Thrown>) {
                    return try database.read { (connection: borrowing SQLite.Connection) throws(Thrown) -> T in try updates(connection) }
                } catch {
                    throw SQLite.Sync.Engine.Error(failure: error)
                }
            }
        }
    #endif

#endif
