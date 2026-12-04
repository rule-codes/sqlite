public import ISO_9075_Foundation
public import SQL
public import Time

extension Time.Instant {
    public struct UnixTimeRepresentation: SQL.QueryRepresentable, Sendable {
        public var queryOutput: Time.Instant

        public init(queryOutput: Time.Instant) {
            self.queryOutput = queryOutput
        }
    }
}

extension Time.Instant.UnixTimeRepresentation {
    public static func _queryFragment(jsonEncoding queryFragment: ISO.`9075`.Fragment) -> ISO.`9075`.Fragment {
        "datetime(\(queryFragment), 'unixepoch')"
    }

    public static func _queryFragment(jsonDecoding queryFragment: ISO.`9075`.Fragment) -> ISO.`9075`.Fragment {
        "unixepoch(\(queryFragment))"
    }
}

extension Time.Instant.UnixTimeRepresentation: SQL.QueryBindable {
    public var queryBinding: ISO.`9075`.Value { .int(queryOutput.secondsSinceUnixEpoch) }
}

extension Time.Instant.UnixTimeRepresentation: SQL.QueryDecodable {
    public init(decoder: inout some SQL.QueryDecoder & ~Escapable) throws(SQL.QueryDecodingError) {
        self.init(queryOutput: Time.Instant(secondsSinceUnixEpoch: try Int64(decoder: &decoder)))
    }
}

extension Time.Instant.UnixTimeRepresentation: SQLite.ColumnType {
    public static var typeAffinity: SQLite.TypeAffinity { Int.typeAffinity }
}
