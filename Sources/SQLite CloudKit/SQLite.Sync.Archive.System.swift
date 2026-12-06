#if CloudKit
    #if canImport(CloudKit)
        import Byte
        public import CloudKit
        public import SQL
        public import SQLite_SQL

        extension SQLite.Sync.Archive {
            /// A record stored as the archive of its system fields.
            public struct System<Record: CKRecord>: SQL.Query.Bindable, SQL.Query.Representable {
                // swift-linter:disable:next compound identifier
                // REASON: the name is the requirement of SQL's query representable and bindable protocols it witnesses.
                public let queryOutput: Record

                public init(queryOutput: Record) {
                    self.queryOutput = queryOutput
                }
            }
        }

        extension SQLite.Sync.Archive.System {
            public init(decoder: inout some SQL::SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
                self.init(queryOutput: try SQLite.Sync.Archive.record([Byte](decoder: &decoder)))
            }

            // swift-linter:disable:next compound identifier
            // REASON: the name is the requirement of SQL's query representable and bindable protocols it witnesses.
            public var queryBinding: ISO.`9075`.Value {
                SQLite.Sync.Archive.bytes(of: queryOutput) { queryOutput.encodeSystemFields(with: $0) }
            }
        }
    #endif
#endif
