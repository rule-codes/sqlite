#if CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine.Error {
            /// Why a record could not be shared or unshared.
            public struct Sharing: Sendable {
                public var recordTableName: String?
                public var recordPrimaryKey: String?
                public let reason: Reason
                public let debugDescription: String

                public init(
                    recordTableName: String? = nil,
                    recordPrimaryKey: String? = nil,
                    reason: Reason,
                    debugDescription: String
                ) {
                    self.recordTableName = recordTableName
                    self.recordPrimaryKey = recordPrimaryKey
                    self.reason = reason
                    self.debugDescription = debugDescription
                }
            }
        }
    #endif
#endif
