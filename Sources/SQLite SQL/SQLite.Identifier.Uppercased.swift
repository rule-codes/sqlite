#if SQL
    public import IETF_RFC_9562
    public import ISO_9075_2
    public import SQL

    extension SQLite.Identifier {
        @frozen public struct Uppercased: SQL.Query.Representable {
            public var output: IETF.RFC.`9562`.UUID

            public init(output: IETF.RFC.`9562`.UUID) {
                self.output = output
            }
        }
    }

    extension SQLite.Identifier.Uppercased: SQL.Query.Bindable {
        public var parameter: ISO.`9075`.`2`.Value { .text(output.string(.hyphenated, case: .upper)) }
    }

    extension SQLite.Identifier.Uppercased: SQL.Query.Decodable {
        public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
            let string = try String(decoder: &decoder)
            do {
                self.init(output: try IETF.RFC.`9562`.UUID(string))
            } catch {
                throw .dataCorrupted("\(string) as a UUID")
            }
        }
    }

    extension SQLite.Identifier.Uppercased: SQLite.Affinity.`Protocol` {
        public static var affinity: SQLite.Affinity { String.affinity }
    }

    extension SQLite.Identifier.Uppercased: Swift.Equatable {}
    extension SQLite.Identifier.Uppercased: Swift.Hashable {}
#endif
