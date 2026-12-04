public import ISO_9075_Foundation
public import SQL
public import Time

extension SQLite.Instant {
    public struct Unix: SQL.QueryRepresentable, Sendable {
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.QueryRepresentable.queryOutput, a requirement the sql package names.
        public var queryOutput: Time.Instant

        public init(queryOutput: Time.Instant) {
            self.queryOutput = queryOutput
        }
    }
}

extension SQLite.Instant.Unix {
    public static func _queryFragment(jsonEncoding queryFragment: ISO.`9075`.Fragment) -> ISO.`9075`.Fragment {
        "datetime(\(queryFragment), 'unixepoch')"
    }

    public static func _queryFragment(jsonDecoding queryFragment: ISO.`9075`.Fragment) -> ISO.`9075`.Fragment {
        "unixepoch(\(queryFragment))"
    }
}

extension SQLite.Instant.Unix: SQL.QueryBindable {
    public var queryBinding: ISO.`9075`.Value { .int(queryOutput.secondsSinceUnixEpoch) }
}

extension SQLite.Instant.Unix: SQL.QueryDecodable {
    public init(decoder: inout some SQL.QueryDecoder & ~Escapable) throws(SQL.QueryDecodingError) {
        self.init(queryOutput: Time.Instant(secondsSinceUnixEpoch: try Int64(decoder: &decoder)))
    }
}

extension SQLite.Instant.Unix: SQLite.Affinity.`Protocol` {
    public static var affinity: SQLite.Affinity { Int.affinity }
}

extension Time.Instant {
    @available(*, deprecated, renamed: "SQLite.Instant.Unix")
    public typealias UnixTimeRepresentation = SQLite.Instant.Unix
}
