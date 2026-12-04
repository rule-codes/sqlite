public import ISO_9075_Foundation
public import SQL
public import Time

extension Time.Instant {
    public struct JulianDayRepresentation: SQL.QueryRepresentable, Sendable {
        public var queryOutput: Time.Instant

        public init(queryOutput: Time.Instant) {
            self.queryOutput = queryOutput
        }
    }
}

extension Time.Instant.JulianDayRepresentation {
    public static func _queryFragment(jsonEncoding queryFragment: ISO.`9075`.Fragment) -> ISO.`9075`.Fragment {
        subsecDateTime([queryFragment, "'julianday'"])
    }

    public static func _queryFragment(jsonDecoding queryFragment: ISO.`9075`.Fragment) -> ISO.`9075`.Fragment {
        "julianday(\(queryFragment))"
    }
}

extension Time.Instant.JulianDayRepresentation: SQL.QueryBindable {
    public var queryBinding: ISO.`9075`.Value {
        .double(
            2_440_587.5
                + (Double(queryOutput.secondsSinceUnixEpoch) + Double(queryOutput.nanosecondFraction) / 1_000_000_000)
                / 86_400
        )
    }
}

extension Time.Instant.JulianDayRepresentation: SQL.QueryDecodable {
    public init(decoder: inout some SQL.QueryDecoder & ~Escapable) throws(SQL.QueryDecodingError) {
        self.init(queryOutput: Time.Instant(secondsSinceUnixEpoch: (try Double(decoder: &decoder) - 2_440_587.5) * 86_400))
    }
}

extension Time.Instant.JulianDayRepresentation: SQLite.ColumnType {
    public static var typeAffinity: SQLite.TypeAffinity { Double.typeAffinity }
}

extension Time.Instant {
    init(secondsSinceUnixEpoch seconds: Double) {
        let whole = seconds.rounded(.down)
        self.init(
            _unchecked: (),
            secondsSinceUnixEpoch: Int64(whole),
            nanosecondFraction: Int32(((seconds - whole) * 1_000_000_000).rounded(.down))
        )
    }
}
