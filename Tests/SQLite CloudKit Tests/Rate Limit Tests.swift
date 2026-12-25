#if SQL && CloudKit && canImport(CloudKit)
    import CloudKit
    import SQL
    import SQLite
    import SQLite_SQL
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import SQLite_Test_Support
    import Synchronization
    import Testing

    extension SQLite.Sync.Engine.Fixture {
        @Suite(.timeLimit(.minutes(5)))
        @MainActor
        final class `Limited requests`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `a share that iCloud limits waits for the time the error gives`() async throws {
                let share = try await limitedShare(failures: [limit(after: 3)])
                await testClock.asleep()

                await testClock.advance(by: .seconds(2))
                #expect(await syncEngine.private.database.access { $0.requested }.isEmpty)

                await testClock.advance(by: .seconds(1))
                try await share.value

                try await syncEngine.metadatabase.read { db in
                    try #expect(SQLite.Sync.Metadata.where(\.isShared).fetch.all(db).count == 1)
                }
            }

            @Test func `a request that stays limited fails after five retries`() async throws {
                let share = try await limitedShare(failures: Array(repeating: limit(after: 1), count: 7))
                for _ in 0..<5 {
                    await testClock.asleep()
                    await testClock.advance(by: .seconds(1))
                }

                await #expect(throws: (any Swift.Error).self) {
                    try await share.value
                }
                #expect(await syncEngine.private.database.access { $0.failures.count } == 1)
                await syncEngine.private.database.access { $0.failures = [] }
            }

            private func limit(after seconds: Double) -> CKError {
                CKError(.requestRateLimited, userInfo: [CKErrorRetryAfterKey: seconds])
            }

            private func limitedShare(failures: [CKError]) async throws -> Task<Void, any Swift.Error> {
                let checklist = Checklist(id: 1, title: "Personal")
                try await userDatabase.userWrite { db in
                    try db.seed { checklist }
                }
                try await syncEngine.process(zoneChangesIn: .private)
                await syncEngine.private.database.access {
                    $0.failures = failures
                    $0.requested = []
                }
                return Task { [syncEngine] in
                    _ = try await syncEngine.share(record: checklist, configure: { _ in })
                }
            }
        }
    }
#endif
