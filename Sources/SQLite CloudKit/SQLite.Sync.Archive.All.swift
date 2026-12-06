#if CloudKit
    #if canImport(CloudKit)
        import Byte
        public import CloudKit
        public import SQL
        public import SQLite_SQL

        extension SQLite.Sync.Archive {
            /// A record stored as the archive of every field.
            public struct All<Record: CKRecord>: SQL.Query.Bindable, SQL.Query.Representable {
                public let queryOutput: Record

                public init(queryOutput: Record) {
                    self.queryOutput = queryOutput
                }
            }
        }

        extension SQLite.Sync.Archive.All {
            public init(decoder: inout some SQL::SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
                self.init(queryOutput: try SQLite.Sync.Archive.record([Byte](decoder: &decoder)))
            }

            public var queryBinding: ISO.`9075`.Value {
                SQLite.Sync.Archive.bytes(of: queryOutput) { queryOutput.encode(with: $0) }
            }
        }
    #endif
#endif
