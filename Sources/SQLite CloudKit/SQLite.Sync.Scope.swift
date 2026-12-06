#if CloudKit
    #if canImport(CloudKit)
        public import CloudKit
        public import SQL
        public import SQLite_SQL

        extension SQLite.Sync {
            /// A CloudKit database scope stored as its raw value.
            public struct Scope: SQL.Query.Bindable, SQL.Query.Representable {
                public let queryOutput: CKDatabase.Scope

                public init(queryOutput: CKDatabase.Scope) {
                    self.queryOutput = queryOutput
                }
            }
        }

        extension SQLite.Sync.Scope {
            public var queryBinding: ISO.`9075`.Value {
                // swift-linter:disable:next raw value access
                // REASON: CKDatabase.Scope is CloudKit's enum, whose raw value is its only integer form.
                .int(Int64(queryOutput.rawValue))
            }

            public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
                let value = try Int(decoder: &decoder)
                guard let queryOutput = CKDatabase.Scope(rawValue: value)
                else { throw .dataCorrupted("\(value) as a database scope") }
                self.init(queryOutput: queryOutput)
            }
        }
    #endif
#endif
