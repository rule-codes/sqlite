public import ISO_9075_Foundation
public import SQL
public import Time

extension SQLite.Instant {
    public struct Julian: SQL.QueryRepresentable, Sendable {
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.QueryRepresentable.queryOutput, a requirement the sql package names.
        public var queryOutput: Time.Instant

        public init(queryOutput: Time.Instant) {
            self.queryOutput = queryOutput
        }
    }
}

extension SQLite.Instant.Julian {
    public static func _queryFragment(jsonEncoding queryFragment: ISO.`9075`.Fragment) -> ISO.`9075`.Fragment {
        subsecDateTime([queryFragment, "'julianday'"])
    }

    public static func _queryFragment(jsonDecoding queryFragment: ISO.`9075`.Fragment) -> ISO.`9075`.Fragment {
        "julianday(\(queryFragment))"
    }
}

extension SQLite.Instant.Julian: SQL.QueryBindable {
    public var queryBinding: ISO.`9075`.Value {
        .double(
            2_440_587.5
                + (Double(queryOutput.secondsSinceUnixEpoch) + Double(queryOutput.nanosecondFraction) / 1_000_000_000)
                / 86_400
        )
    }
}

extension SQLite.Instant.Julian: SQL.QueryDecodable {
    public init(decoder: inout some SQL.QueryDecoder & ~Escapable) throws(SQL.QueryDecodingError) {
        self.init(queryOutput: Time.Instant(secondsSinceUnixEpoch: (try Double(decoder: &decoder) - 2_440_587.5) * 86_400))
    }
}

extension SQLite.Instant.Julian: SQLite.Affinity.`Protocol` {
    public static var affinity: SQLite.Affinity { Double.affinity }
}

extension Time.Instant {
    @available(*, deprecated, renamed: "SQLite.Instant.Julian")
    public typealias JulianDayRepresentation = SQLite.Instant.Julian
}
