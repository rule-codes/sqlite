#if SQL
    public import ISO_9075_2
    public import SQL
    public import Time

    extension SQLite.Instant {
        @frozen public struct Julian: SQL.Query.Representable {
            public var output: Time.Instant

            public init(output: Time.Instant) {
                self.output = output
            }
        }
    }

    extension SQLite.Instant.Julian {
        public static func _queryFragment(jsonEncoding fragment: ISO.`9075`.`2`.Fragment) -> ISO.`9075`.`2`.Fragment {
            subsecDateTime([fragment, "'julianday'"])
        }

        public static func _queryFragment(jsonDecoding fragment: ISO.`9075`.`2`.Fragment) -> ISO.`9075`.`2`.Fragment {
            "julianday(\(fragment))"
        }
    }

    extension SQLite.Instant.Julian: SQL.Query.Bindable {
        public var parameter: ISO.`9075`.`2`.Value {
            .double(
                2_440_587.5
                    + (Double(output.seconds) + Double(output.nanoseconds) / 1_000_000_000)
                    / 86_400
            )
        }
    }

    extension SQLite.Instant.Julian: SQL.Query.Decodable {
        public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
            let day = try Double(decoder: &decoder)
            do throws(Time.Instant.Error) {
                self.init(output: try Time.Instant(secondsSinceUnixEpoch: (day - 2_440_587.5) * 86_400))
            } catch {
                throw .overflow("\(day) as a Julian day")
            }
        }
    }

    extension SQLite.Instant.Julian: SQLite.Affinity.`Protocol` {
        public static var affinity: SQLite.Affinity { Double.affinity }
    }

    extension SQLite.Instant.Julian: Swift.Equatable {}
    extension SQLite.Instant.Julian: Swift.Hashable {}
#endif
