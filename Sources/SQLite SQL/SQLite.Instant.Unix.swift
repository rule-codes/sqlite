public import ISO_9075_Foundation
public import SQL
public import Time

extension SQLite.Instant {
    public struct Unix: SQL.Query.Representable, Sendable {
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

extension SQLite.Instant.Unix: SQL.Query.Bindable {
    public var queryBinding: ISO.`9075`.Value { .int(queryOutput.seconds) }
}

extension SQLite.Instant.Unix: SQL.Query.Decodable {
    public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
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
