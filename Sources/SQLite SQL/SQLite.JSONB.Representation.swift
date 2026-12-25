#if SQL
    public import ISO_9075_2
    public import SQL

    extension SQLite.JSONB {
        @frozen public struct Representation<QueryOutput: Codable>: Codable, SQL.Query.Representable {
            public var output: QueryOutput

            public init(output: QueryOutput) {
                self.output = output
            }
        }
    }

    extension SQLite.JSONB.Representation: Equatable where QueryOutput: Equatable {}
    extension SQLite.JSONB.Representation: Hashable where QueryOutput: Hashable {}
    extension SQLite.JSONB.Representation: Sendable where QueryOutput: Sendable {}

    extension SQLite.JSONB.Representation: SQL.Query.Bindable {
        public var parameter: ISO.`9075`.`2`.Value {
            SQLite.JSON.Representation(output: output).parameter
        }

        public var fragment: ISO.`9075`.`2`.Fragment {
            "jsonb(\(parameter))"
        }
    }

    extension SQLite.JSONB.Representation: SQL.Query.Decodable {
        public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
            self.init(output: try SQLite.JSON.Representation<QueryOutput>(decoder: &decoder).output)
        }
    }

    extension SQLite.JSONB.Representation: SQLite.Affinity.`Protocol` {
        public static var affinity: SQLite.Affinity { .blob }
    }

    extension SQLite.JSONB.Representation {
        public static func fragment(decoding fragment: ISO.`9075`.`2`.Fragment) -> ISO.`9075`.`2`.Fragment {
            "json(\(fragment))"
        }
    }
#endif
