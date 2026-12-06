#if CloudKit
    #if canImport(CloudKit)
        package import ISO_9075_Call_Level_Interface
        package import SQLite

        /// The database a sync engine synchronizes. A write through it is the engine's own: the triggers that queue
        /// changes for CloudKit see ``_isSynchronizingChanges`` and stay quiet.
        package struct UserDatabase: Sendable {
            package let database: SQLite.Database

            package init(database: SQLite.Database) {
                self.database = database
            }
        }

        extension UserDatabase {

            /// The same database, as the Institute's ``SQLite/Database``.
            package var sqliteDatabase: SQLite.Database { database }

            var path: String {
                database.path == ":memory:" ? "" : database.path
            }

            /// What the body throws comes out as the engine's error, and a failing statement as its database error.
            /// The body runs in this task, on the writer, so it sees the task-local `_isSynchronizingChanges` set
            /// around it.
            package func write<T: Sendable, Thrown>(
                _ updates: @Sendable (borrowing SQLite.Connection) throws(Thrown) -> T
            ) async throws(SQLite.Sync.Engine.Error) -> T {
                try await write(transaction: .opened, updates)
            }

            /// A write in `transaction`: ``SQLite/Database/Transaction/omitted`` for what a transaction refuses,
            /// attaching a database.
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

            /// A read on the caller's thread, for code with no asynchronous context.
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
