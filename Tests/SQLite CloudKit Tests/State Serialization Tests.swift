#if SQL && CloudKit && canImport(CloudKit)
    import CloudKit
    import Foundation
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import Testing

    extension SQLite.Sync.Engine.Fixture {
        @MainActor
        final class `State serialization`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            private static func state(bytes count: Int) throws -> CKSyncEngine.State.Serialization {
                var generator = SystemRandomNumberGenerator()
                let bytes = Data((0..<count).map { _ in UInt8.random(in: .min ... .max, using: &generator) })
                let json = #"{"data":"\#(bytes.base64EncodedString())"}"#
                return try JSONDecoder().decode(CKSyncEngine.State.Serialization.self, from: Data(json.utf8))
            }

            @Test(.timeLimit(.minutes(1))) func `a stored state reads back as the same state`() async throws {
                let state = try Self.state(bytes: 4096)
                await syncEngine.handleStateUpdate(stateSerialization: state, syncEngine: syncEngine.private)

                let stored = try SQLite.Sync.Engine.State.Serialization.stored(.private, in: syncEngine.metadatabase)
                let read = try #require(stored)
                #expect(try SQLite.Sync.Engine.State.Serialization.Encoded(read) == SQLite.Sync.Engine.State.Serialization.Encoded(state))
                #expect(try SQLite.Sync.Engine.State.Serialization.stored(.shared, in: syncEngine.metadatabase) == nil)
            }

            @Test(.timeLimit(.minutes(1))) func `a state stored as an array of numbers still reads back`() async throws {
                let state = try Self.state(bytes: 4096)
                let earlier = SQLite.JSON.Representation(output: state).parameter
                guard case .text(let text) = earlier else {
                    Issue.record("The earlier representation bound \(earlier), not text")
                    return
                }
                #expect(text.hasPrefix(#"{"data":["#))
                try await syncEngine.metadatabase.write { db in
                    try SQLite.Sync.Engine.State.Serialization.upsert {
                        SQLite.Sync.Engine.State.Serialization.Draft(scope: .private, data: .init(text: text))
                    }
                    .execute(db)
                }

                let stored = try SQLite.Sync.Engine.State.Serialization.stored(.private, in: syncEngine.metadatabase)
                let read = try #require(stored)
                #expect(try SQLite.Sync.Engine.State.Serialization.Encoded(read) == SQLite.Sync.Engine.State.Serialization.Encoded(state))
            }

            @Test(.timeLimit(.minutes(1))) func `a large state is stored as about 4 characters per 3 bytes`() async throws {
                let count = 1 << 20
                let state = try Self.state(bytes: count)
                await syncEngine.handleStateUpdate(stateSerialization: state, syncEngine: syncEngine.private)

                let length = try await syncEngine.metadatabase.read { db in
                    try #sql(#"SELECT length("data") FROM "rulecodes_icloud_stateSerialization""#, as: Int.self)
                        .fetch.one(db)
                }
                let stored = try #require(length)
                #expect(stored >= count * 4 / 3)
                #expect(stored <= count * 4 / 3 + 64)
            }
        }
    }
#endif
