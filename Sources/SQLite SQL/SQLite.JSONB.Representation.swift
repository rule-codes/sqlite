public import ISO_9075_Foundation
public import SQL

extension SQLite.JSONB {
    public struct Representation<QueryOutput: Codable>: Codable, SQL.Query.Representable {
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

extension SQLite.JSONB.Representation: SQL.Query.Bindable {
    public var queryBinding: ISO.`9075`.Value {
        SQLite.JSON.Representation(queryOutput: queryOutput).queryBinding
    }

    public var queryFragment: ISO.`9075`.Fragment {
        "jsonb(\(queryBinding))"
    }
}

extension SQLite.JSONB.Representation: SQL.Query.Decodable {
    public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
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
