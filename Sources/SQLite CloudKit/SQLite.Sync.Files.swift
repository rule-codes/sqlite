#if CloudKit
    #if canImport(CloudKit) && canImport(CryptoKit)
        public import CloudKit
        public import SQLite_SQL

        extension SQLite.Sync {
            public protocol Files: Sendable {
                func load(_ url: URL) throws(SQLite.Sync.Engine.Error) -> Data
                func save(_ data: Data, to url: URL) throws(SQLite.Sync.Engine.Error)
                func sha256(of url: URL) -> Data?
                var scratch: URL { get }
            }
        }
    #endif
#endif
