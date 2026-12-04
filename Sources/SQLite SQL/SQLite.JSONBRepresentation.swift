public import ISO_9075_Foundation
public import SQL

extension SQLite {
    public struct JSONBRepresentation<QueryOutput: Codable>: Codable, SQL.QueryRepresentable {
        public var queryOutput: QueryOutput

        public init(queryOutput: QueryOutput) {
            self.queryOutput = queryOutput
        }
    }
}

extension SQLite.JSONBRepresentation: Equatable where QueryOutput: Equatable {}
extension SQLite.JSONBRepresentation: Hashable where QueryOutput: Hashable {}
extension SQLite.JSONBRepresentation: Sendable where QueryOutput: Sendable {}

extension SQLite.JSONBRepresentation: SQL.QueryBindable {
    public var queryBinding: ISO.`9075`.Value {
        SQLite.JSONRepresentation(queryOutput: queryOutput).queryBinding
    }

    public var queryFragment: ISO.`9075`.Fragment {
        "jsonb(\(queryBinding))"
    }
}

extension SQLite.JSONBRepresentation: SQL.QueryDecodable {
    public init(decoder: inout some SQL.QueryDecoder & ~Escapable) throws(SQL.QueryDecodingError) {
        self.init(queryOutput: try SQLite.JSONRepresentation<QueryOutput>(decoder: &decoder).queryOutput)
    }
}

extension SQLite.JSONBRepresentation: SQLite.ColumnType {
    public static var typeAffinity: SQLite.TypeAffinity { .blob }
}

extension SQLite.JSONBRepresentation {
    public static func queryFragment(decoding queryFragment: ISO.`9075`.Fragment) -> ISO.`9075`.Fragment {
        "json(\(queryFragment))"
    }
}
