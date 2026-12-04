import Byte
public import ISO_9075_Foundation
public import RFC_4122
public import SQL

extension IETF.RFC.`4122`.UUID {
    public struct BytesRepresentation: SQL.QueryRepresentable, Sendable {
        public var queryOutput: IETF.RFC.`4122`.UUID

        public init(queryOutput: IETF.RFC.`4122`.UUID) {
            self.queryOutput = queryOutput
        }
    }
}

extension IETF.RFC.`4122`.UUID.BytesRepresentation: SQL.QueryBindable {
    public var queryBinding: ISO.`9075`.Value { .blob(queryOutput.byteArray.map(Byte.init(bitPattern:))) }
}

extension IETF.RFC.`4122`.UUID.BytesRepresentation: SQL.QueryDecodable {
    public init(decoder: inout some SQL.QueryDecoder & ~Escapable) throws(SQL.QueryDecodingError) {
        let bytes = try [Byte](decoder: &decoder)
        do {
            self.init(queryOutput: try IETF.RFC.`4122`.UUID(bytes.map(\.bitPattern)))
        } catch {
            throw .dataCorrupted("\(bytes.count) bytes as a UUID")
        }
    }
}

extension IETF.RFC.`4122`.UUID.BytesRepresentation: SQLite.ColumnType {
    public static var typeAffinity: SQLite.TypeAffinity { [Byte].typeAffinity }
}

extension IETF.RFC.`4122`.UUID.BytesRepresentation {
    public static func _queryFragment(jsonEncoding queryFragment: ISO.`9075`.Fragment) -> ISO.`9075`.Fragment {
        """
        CASE WHEN \(queryFragment) IS NULL THEN NULL ELSE lower(printf('%s-%s-%s-%s-%s', \
        substr(hex(\(queryFragment)), 1, 8), \
        substr(hex(\(queryFragment)), 9, 4), \
        substr(hex(\(queryFragment)), 13, 4), \
        substr(hex(\(queryFragment)), 17, 4), \
        substr(hex(\(queryFragment)), 21, 12))) END
        """
    }
}
