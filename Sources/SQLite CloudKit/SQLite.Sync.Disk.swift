#if CloudKit
    #if canImport(CloudKit) && canImport(CryptoKit)
        public import CloudKit
        import CryptoKit
        public import SQLite_SQL

        extension SQLite.Sync {
            /// The files of the assets on disk, in the system's temporary directory.
            public struct Disk: SQLite.Sync.Files {
                public init() {}
            }
        }

        extension SQLite.Sync.Disk {
            public func load(_ url: URL) throws(SQLite.Sync.Engine.Error) -> Data {
                do {
                    return try Data(contentsOf: url)
                } catch {
                    throw SQLite.Sync.Engine.Error(error)
                }
            }

            public func save(_ data: Data, to url: URL) throws(SQLite.Sync.Engine.Error) {
                do {
                    try data.write(to: url)
                } catch {
                    throw SQLite.Sync.Engine.Error(error)
                }
            }

            /// The digest of the file at `url`, read a megabyte at a time, or nil when it cannot be read.
            public func sha256(of url: URL) -> Data? {
                // swift-linter:disable:next try optional
                // REASON: a file that cannot be opened has no hash, which this method returns as nil.
                guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
                defer { try? handle.close() }
                var hasher = SHA256()
                while true {
                    let chunk: Data?
                    do {
                        chunk = try autoreleasepool { try handle.read(upToCount: 1024 * 1024) }
                    } catch {
                        return nil
                    }
                    guard let chunk, !chunk.isEmpty else { break }
                    hasher.update(data: chunk)
                }
                return Data(hasher.finalize())
            }

            public var scratch: URL {
                URL(fileURLWithPath: NSTemporaryDirectory())
            }
        }
    #endif
#endif
