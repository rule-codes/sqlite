#if SQL && CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            // UNFROZEN: its engine is internal, so its layout cannot be part of the ABI.
            public struct Local: Sendable {
                let engine: SQLite.Sync.Engine
            }
        }

        extension SQLite.Sync.Engine.Local {
            public func start() async throws(SQLite.Sync.Engine.Error) {
                try await engine.start()
            }

            public func stop() {
                engine.stop()
            }

            public func forget() async throws(SQLite.Sync.Engine.Error) {
                try await engine.forget()
            }

            public func removeAll() async throws(SQLite.Sync.Engine.Error) {
                try await engine.removeAll()
            }
        }
    #endif
#endif
