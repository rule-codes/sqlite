#if SQL && CloudKit && canImport(CloudKit)
    import CloudKit
    import Foundation
    import SQLite
    import SQLite_SQL
    import Path
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import Testing

    extension SQLite.Sync.Engine {
        @MainActor
        @Suite(.timeLimit(.minutes(5))) struct Unattached {
            @Test func `starts on a database without an attached metadatabase`() async throws {
                let database = try SQLite.Database(
                    path: try Path::Path(
                        validating: "\(NSTemporaryDirectory())\(ProcessInfo.processInfo.globallyUniqueString)"
                    )
                )
                _ = try await SQLite.Sync.Engine(
                    container: SQLite.Sync.Engine.Mock.Container(
                        containerIdentifier: "iCloud.codes.rule.SQLite.Testing"
                    ),
                    userDatabase: UserDatabase(database: database),
                    tables: SQLite.Sync.Registry()
                )
            }
        }
    }
#endif
