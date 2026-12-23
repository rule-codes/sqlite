#if CloudKit
    #if canImport(CloudKit)
        public import CloudKit
        public import SQL
        public import SQLite_SQL

        extension SQLite.Sync {
            @frozen public struct Scope: SQL.Query.Bindable, SQL.Query.Representable {
                // swift-linter:disable:next compound identifier
                // REASON: the name is the requirement of SQL's query representable and bindable protocols it witnesses.
                public let output: CKDatabase.Scope

                public init(output: CKDatabase.Scope) {
                    self.output = output
                }
            }
        }

        extension Int64 {
            fileprivate init(_ scope: CKDatabase.Scope) {
                self.init(scope.rawValue)
            }
        }

        extension SQLite.Sync.Scope {
            // swift-linter:disable:next compound identifier
            // REASON: the name is the requirement of SQL's query representable and bindable protocols it witnesses.
            public var parameter: ISO.`9075`.Value {
                .int(Int64(output))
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
