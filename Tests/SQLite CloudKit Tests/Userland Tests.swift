#if CloudKit && canImport(CloudKit)
    import Dependency
    import CloudKit
    import Foundation
    import SQL
    import SQLite
    import SQLite_SQL
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import Testing

    @MainActor
    @Suite(.timeLimit(.minutes(5))) struct `Userland Tests` {
        @Test func `a fetch observes rows written to a synchronized database`() async throws {
            let database = try await cloudKitTestDatabase(
                containerIdentifier: "tests",
                attachMetadatabase: false
            )
            let syncEngine = try await SQLite.Sync.Engine(
                for: database,
                tables: Alpha.self,
                Beta.self,
                Gamma.self,
                containerIdentifier: "tests",
                now: { Date(timeIntervalSince1970: 1) },
                context: .test
            )

            do {
                defer { withExtendedLifetime(syncEngine) {} }
                try await database.write { db in
                    try db.seed {
                        Alpha.Draft(id: 1)
                    }
                }
                @SQLite.Observed.All(database: database) var modelAs: [Alpha]
                #expect(modelAs == [Alpha(id: 1, isEven: true)])
            }
        }
    }
#endif
