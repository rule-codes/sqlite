import Byte
public import ISO_9075_Foundation
public import IETF_RFC_4122
public import SQL

extension SQLite.Identifier {
    public struct Bytes: SQL.Query.Representable, Sendable {
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.QueryRepresentable.queryOutput, a requirement the sql package names.
        public var queryOutput: IETF.RFC.`4122`.UUID

        public init(queryOutput: IETF.RFC.`4122`.UUID) {
            self.queryOutput = queryOutput
        }
    }
}

extension SQLite.Identifier.Bytes: SQL.Query.Bindable {
    public var queryBinding: ISO.`9075`.Value { .blob(queryOutput.byteArray.map(Byte.init(bitPattern:))) }
}

extension SQLite.Identifier.Bytes: SQL.Query.Decodable {
    public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
        let bytes = try [Byte](decoder: &decoder)
        do {
            self.init(queryOutput: try IETF.RFC.`4122`.UUID(bytes.map(\.bitPattern)))
        } catch {
            throw .dataCorrupted("\(bytes.count) bytes as a UUID")
        }
    }
}

extension SQLite.Identifier.Bytes: SQLite.Affinity.`Protocol` {
    public static var affinity: SQLite.Affinity { [Byte].affinity }
}

extension SQLite.Identifier.Bytes {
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

extension IETF.RFC.`4122`.UUID {
    @available(*, deprecated, renamed: "SQLite.Identifier.Bytes")
    public typealias BytesRepresentation = SQLite.Identifier.Bytes
}
