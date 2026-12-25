#if SQL && CloudKit && canImport(CloudKit)
    import CloudKit
    import Foundation
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    @_spi(Testing) import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import Synchronization
    import Testing

    extension SQLite.Sync.Engine.Mock {
        @Suite(.timeLimit(.minutes(5))) struct Devices {
            @Table("notes") struct Note: Equatable {
                let id: String
                var body: String
            }

            struct Device {
                let database: SQLite.Database
                let engine: SQLite.Sync.Engine

                init(mock: SQLite.Sync.Engine.Mock, delegate: some SQLite.Sync.Engine.Delegate = SQLite.Sync.Engine.Reset()) async throws {
                    database = try SQLite.Database()
                    try await database.write {
                        try #sql("CREATE TABLE notes (id TEXT PRIMARY KEY NOT NULL, body TEXT NOT NULL ON CONFLICT REPLACE DEFAULT '') STRICT").execute($0)
                    }
                    engine = try await SQLite.Sync.Engine(for: database, tables: Note.self, mock: mock, delegate: delegate)
                }

                func start() async throws {
                    try await engine.start()
                    await engine.receive(.signIn(currentUser: CKRecord.ID(recordName: "_user")))
                }

                func sync() async throws {
                    try await engine.send()
                    try await engine.fetch()
                }

                func ids() throws -> [String] {
                    try database.read { try Note.order(by: \.id).select(\.id).fetch.all($0) }
                }
            }

            final class Caller: SQLite.Sync.Engine.Delegate {
                let nested: Bool
                // SAFETY: the engine takes its delegate first, so it is set once afterwards; a Mutex holds a reference, as an Atomic cannot.
                let engine = Mutex<SQLite.Sync.Engine?>(nil)

                init(nested: Bool) { self.nested = nested }

                func account(
                    changed changeType: CKSyncEngine.Event.AccountChange.ChangeType,
                    in local: SQLite.Sync.Engine.Local
                ) async {
                    let engine = engine.withLock { $0 }
                    let call = { @Sendable () async in
                        do throws(SQLite.Sync.Engine.Error) {
                            try await engine?.send()
                        } catch {
                            Issue.record(error)
                        }
                    }
                    if nested { await Task(operation: call).value } else { await call() }
                }
            }

            @Test func `a deletion reaches every device, not only the first to fetch`() async throws {
                let mock = SQLite.Sync.Engine.Mock()
                var devices: [Device] = []
                for _ in 0..<3 { devices.append(try await Device(mock: mock)) }
                for device in devices { try await device.start() }
                try await devices[0].database.write {
                    try #sql("INSERT INTO notes (id, body) VALUES ('a', 'one'), ('b', 'two')").execute($0)
                }
                for device in devices { try await device.sync() }
                #expect(try devices.allSatisfy { try $0.ids() == ["a", "b"] })

                try await devices[1].database.write { try #sql("DELETE FROM notes WHERE id = 'a'").execute($0) }
                try await devices[1].sync()
                try await devices[0].sync()
                try await devices[2].sync()
                for device in devices { #expect(try device.ids() == ["b"]) }
                #expect(await mock.records(in: devices[0].engine.zone).map(\.recordID.recordName) == ["b:notes"])
            }

            #if os(macOS)
                @Test(arguments: [false, true])
                func `a call into the engine from its callback fails, also from a task that the callback starts`(nested: Bool) async throws {
                    let result = await #expect(
                        processExitsWith: .failure,
                        observing: [\.standardErrorContent]
                    ) { [nested = nested as Bool] in
                        let caller = Caller(nested: nested)
                        let device = try await Device(mock: SQLite.Sync.Engine.Mock(), delegate: caller)
                        caller.engine.withLock { $0 = device.engine }
                        try await device.start()
                    }
                    let failed = try #require(result)
                    #expect(
                        String(decoding: failed.standardErrorContent, as: UTF8.self)
                            .contains("Cannot await a call into CKSyncEngine from within a delegate callback.")
                    )
                }
            #endif

            @Test func `more changes than one batch holds all reach the cloud in one send`() async throws {
                let mock = SQLite.Sync.Engine.Mock()
                let device = try await Device(mock: mock)
                let other = try await Device(mock: mock)
                try await device.start()
                try await other.start()
                let ids = (0..<450).map { "n\($0)" }
                try await device.database.write { db in
                    for id in ids { try Note.insert { Note(id: id, body: "x") }.execute(db) }
                }
                try await device.sync()
                #expect(await mock.records(in: device.engine.zone).count == 450)
                try await other.sync()
                #expect(try other.ids().count == 450)
            }
        }
    }
#endif
