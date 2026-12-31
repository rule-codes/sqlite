#if SQL
    import Byte
    public import IETF_RFC_9562
    public import ISO_9075_2
    public import SQL

    extension SQLite.Identifier {
        @frozen public struct Bytes: SQL.Query.Representable {
            public var output: IETF.RFC.`9562`.UUID

            public init(output: IETF.RFC.`9562`.UUID) {
                self.output = output
            }
        }
    }

    extension SQLite.Identifier.Bytes: SQL.Query.Bindable {
        public var parameter: ISO.`9075`.`2`.Value { .blob(output.byteArray.map(Byte.init(bitPattern:))) }
    }

    extension SQLite.Identifier.Bytes: SQL.Query.Decodable {
        public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
            let bytes = try [Byte](decoder: &decoder)
            do {
                self.init(output: try IETF.RFC.`9562`.UUID(bytes.map(\.bitPattern)))
            } catch {
                throw .dataCorrupted("\(bytes.count) bytes as a UUID")
            }
        }
    }

    extension SQLite.Identifier.Bytes: SQLite.Affinity.`Protocol` {
        public static var affinity: SQLite.Affinity { [Byte].affinity }
    }

    extension SQLite.Identifier.Bytes {
        public static func _queryFragment(jsonEncoding fragment: ISO.`9075`.`2`.Fragment) -> ISO.`9075`.`2`.Fragment {
            """
            CASE WHEN \(fragment) IS NULL THEN NULL ELSE lower(printf('%s-%s-%s-%s-%s', \
            substr(hex(\(fragment)), 1, 8), \
            substr(hex(\(fragment)), 9, 4), \
            substr(hex(\(fragment)), 13, 4), \
            substr(hex(\(fragment)), 17, 4), \
            substr(hex(\(fragment)), 21, 12))) END
            """
        }
    }

    extension SQLite.Identifier.Bytes: Swift.Equatable {}
    extension SQLite.Identifier.Bytes: Swift.Hashable {}
#endif
