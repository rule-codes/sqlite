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
        final class `Full iCloud storage`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            private let delegate: QuotaRecordingDelegate

            init() async throws {
                let delegate = QuotaRecordingDelegate()
                self.delegate = delegate
                try await super.init(delegate: delegate)
            }

            @Test func `a refused record is sent again once a save succeeds`() async throws {
                await syncEngine.private.database.access { $0.quota = 0 }
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                #expect(delegate.events.withLock { $0 } == [Event(quota: .exceeded, scope: .private)])
                #expect(syncEngine.private.state.pendingRecordZoneChanges.isEmpty)

                await syncEngine.private.database.access { $0.quota = .max }
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 2, title: "Work")
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                #expect(
                    delegate.events.withLock { $0 }
                        == [Event(quota: .exceeded, scope: .private), Event(quota: .restored, scope: .private)]
                )
                #expect(
                    syncEngine.private.state.pendingRecordZoneChanges == [.saveRecord(Checklist.recordID(for: 1))]
                )

                try await syncEngine.process(zoneChangesIn: .private)

                let saved = try await syncEngine.private.database.record(for: Checklist.recordID(for: 1))
                #expect(saved.encryptedValues["title"] as? String == "Personal")
            }
        }
    }

    private struct Event: Equatable, Sendable {
        let quota: SQLite.Sync.Engine.Quota
        let scope: CKDatabase.Scope
    }

    private final class QuotaRecordingDelegate: SQLite.Sync.Engine.Delegate {
        // SAFETY: the engine writes from its callbacks and the test reads from its own task; no await inside.
        let events = Mutex<[Event]>([])

        func quota(_ quota: SQLite.Sync.Engine.Quota, in scope: CKDatabase.Scope) async {
            events.withLock { $0.append(Event(quota: quota, scope: scope)) }
        }
    }
#endif
