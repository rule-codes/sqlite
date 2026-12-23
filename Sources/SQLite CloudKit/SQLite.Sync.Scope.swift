#if CloudKit
    #if canImport(CloudKit)
        public import CloudKit
        public import SQL
        public import SQLite_SQL

        extension SQLite.Sync {
            @frozen public struct Scope: SQL.Query.Bindable, SQL.Query.Representable {
                public let output: CKDatabase.Scope

                public init(output: CKDatabase.Scope) {
                    self.output = output
                }
            }
        }

        extension SQLite.Sync.Scope {
            public var parameter: ISO.`9075`.Value {
                // swift-linter:disable:next raw value access
                // REASON: CKDatabase.Scope is CloudKit's enum, whose raw value is its only integer form.
                .int(Int64(output.rawValue))
            }

            public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
                let value = try Int(decoder: &decoder)
                guard let output = CKDatabase.Scope(rawValue: value)
                else { throw .dataCorrupted("\(value) as a database scope") }
                self.init(output: output)
            }
        }
    #endif
#endif
