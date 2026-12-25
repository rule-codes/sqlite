#if SQL && CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine.Error {
            @frozen public struct Sharing: Sendable {
                public var table: String?
                public var primaryKey: String?
                public let reason: Reason
                public let debugDescription: String

                public init(
                    table: String? = nil,
                    primaryKey: String? = nil,
                    reason: Reason,
                    debugDescription: String
                ) {
                    self.table = table
                    self.primaryKey = primaryKey
                    self.reason = reason
                    self.debugDescription = debugDescription
                }
            }
        }
    #endif
#endif
