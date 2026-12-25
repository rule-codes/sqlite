#if SQL && CloudKit
    #if canImport(CloudKit)
        import Byte
        public import CloudKit
        public import SQL
        public import SQLite_SQL

        extension SQLite.Sync.Archive {
            @frozen public struct System<Record: CKRecord>: SQL.Query.Bindable, SQL.Query.Representable {
                public let output: Record

                public init(output: Record) {
                    self.output = output
                }
            }
        }

        extension SQLite.Sync.Archive.System {
            public init(decoder: inout some SQL::SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
                self.init(output: try SQLite.Sync.Archive.record([Byte](decoder: &decoder)))
            }

            public var parameter: ISO.`9075`.`2`.Value {
                SQLite.Sync.Archive.bytes(of: output) { output.encodeSystemFields(with: $0) }
            }
        }
    #endif
#endif
