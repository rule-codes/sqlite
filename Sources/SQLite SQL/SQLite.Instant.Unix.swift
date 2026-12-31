#if SQL
    public import ISO_9075_2
    public import SQL
    public import Time

    extension SQLite.Instant {
        @frozen public struct Unix: SQL.Query.Representable {
            public var output: Time.Instant

            public init(output: Time.Instant) {
                self.output = output
            }
        }
    }

    extension SQLite.Instant.Unix {
        public static func _queryFragment(jsonEncoding fragment: ISO.`9075`.`2`.Fragment) -> ISO.`9075`.`2`.Fragment {
            "datetime(\(fragment), 'unixepoch')"
        }

        public static func _queryFragment(jsonDecoding fragment: ISO.`9075`.`2`.Fragment) -> ISO.`9075`.`2`.Fragment {
            "unixepoch(\(fragment))"
        }
    }

    extension SQLite.Instant.Unix: SQL.Query.Bindable {
        public var parameter: ISO.`9075`.`2`.Value { .int(output.seconds) }
    }

    extension SQLite.Instant.Unix: SQL.Query.Decodable {
        public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
            self.init(output: Time.Instant(secondsSinceUnixEpoch: try Int64(decoder: &decoder)))
        }
    }

    extension SQLite.Instant.Unix: SQLite.Affinity.`Protocol` {
        public static var affinity: SQLite.Affinity { Int.affinity }
    }

    extension SQLite.Instant.Unix: Swift.Equatable {}
    extension SQLite.Instant.Unix: Swift.Hashable {}
#endif
