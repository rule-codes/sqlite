#if CloudKit
    #if canImport(CloudKit) && canImport(CryptoKit)
        public import CloudKit
        import CryptoKit
        package import Synchronization
        public import SQLite_SQL

        extension SQLite.Sync {
            public final class Memory: SQLite.Sync.Files {
                // swift-linter:disable:next lock without reason
                // REASON: SQLite.Sync.Files is a synchronous protocol called from database transactions; no await inside.
                package let storage = Mutex<[URL: Data]>([:])

                public init() {}
            }
        }

        extension SQLite.Sync.Memory {
            public func load(_ url: URL) throws(SQLite.Sync.Engine.Error) -> Data {
                guard let data = storage.withLock({ $0[url] }) else {
                    throw SQLite.Sync.Engine.Error(CocoaError(.fileNoSuchFile))
                }
                return data
            }

            public func save(_ data: Data, to url: URL) throws(SQLite.Sync.Engine.Error) {
                storage.withLock { $0[url] = data }
            }

            public func sha256(of url: URL) -> Data? {
                storage.withLock {
                    $0[url].map { Data(SHA256.hash(data: $0)) }
                }
            }

            public var scratch: URL {
                URL(fileURLWithPath: "/tmp")
            }
        }
    #endif
#endif
