public import ISO_9075_Foundation
public import SQL

extension SQLite.JSONB {
    public struct Representation<QueryOutput: Codable>: Codable, SQL.QueryRepresentable {
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.QueryRepresentable.queryOutput, a requirement the sql package names.
        public var queryOutput: QueryOutput

        public init(queryOutput: QueryOutput) {
            self.queryOutput = queryOutput
        }
    }
}

extension SQLite.JSONB.Representation: Equatable where QueryOutput: Equatable {}
extension SQLite.JSONB.Representation: Hashable where QueryOutput: Hashable {}
extension SQLite.JSONB.Representation: Sendable where QueryOutput: Sendable {}

extension SQLite.JSONB.Representation: SQL.QueryBindable {
    public var queryBinding: ISO.`9075`.Value {
        SQLite.JSON.Representation(queryOutput: queryOutput).queryBinding
    }

    public var queryFragment: ISO.`9075`.Fragment {
        "jsonb(\(queryBinding))"
    }
}

extension SQLite.JSONB.Representation: SQL.QueryDecodable {
    public init(decoder: inout some SQL.QueryDecoder & ~Escapable) throws(SQL.QueryDecodingError) {
        self.init(queryOutput: try SQLite.JSON.Representation<QueryOutput>(decoder: &decoder).queryOutput)
    }
}

extension SQLite.JSONB.Representation: SQLite.Affinity.`Protocol` {
    public static var affinity: SQLite.Affinity { .blob }
}

extension SQLite.JSONB.Representation {
    // swift-linter:disable:next compound identifier
    // REASON: witness of SQL.QueryRepresentable.queryFragment(decoding:), a requirement the sql package names.
    public static func queryFragment(decoding queryFragment: ISO.`9075`.Fragment) -> ISO.`9075`.Fragment {
        "json(\(queryFragment))"
    }
}

extension SQLite {
    @available(*, deprecated, renamed: "JSONB.Representation")
    public typealias JSONBRepresentation<QueryOutput: Codable> = JSONB.Representation<QueryOutput>
}
