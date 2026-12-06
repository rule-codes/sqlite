internal import Byte
public import ISO_9075_Foundation
internal import JSON
public import SQL

extension SQLite.JSON {
    public struct Representation<QueryOutput: Codable>: Codable, SQL.Query.Representable {
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.QueryRepresentable.queryOutput, a requirement the sql package names.
        public var queryOutput: QueryOutput

        public init(queryOutput: QueryOutput) {
            self.queryOutput = queryOutput
        }
    }
}

extension SQLite.JSON.Representation: Equatable where QueryOutput: Equatable {}
extension SQLite.JSON.Representation: Hashable where QueryOutput: Hashable {}
extension SQLite.JSON.Representation: Sendable where QueryOutput: Sendable {}

extension SQLite.JSON.Representation: SQL.Query.Bindable {
    public var queryBinding: ISO.`9075`.Value {
        do throws(Swift.EncodingError) {
            let bytes = try JSON::JSON.encode(queryOutput, options: Self.options)
            return .text(String(decoding: bytes.map(\.bitPattern), as: UTF8.self))
        } catch {
            return .invalid(ISO.`9075`.Value.Failure(error))
        }
    }
}

extension SQLite.JSON.Representation: SQL.Query.Decodable {
    public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
        let text = try String(decoder: &decoder)
        do throws(Swift.DecodingError) {
            self.init(queryOutput: try JSON::JSON.decode(QueryOutput.self, from: [Byte](utf8: text)))
        } catch {
            throw .dataCorrupted("\(text) as JSON \(QueryOutput.self)")
        }
    }
}

extension SQLite.JSON.Representation {
    public static func _queryFragment(jsonEncoding queryFragment: ISO.`9075`.Fragment) -> ISO.`9075`.Fragment {
        "json(\(queryFragment))"
    }

    /// JSON text with the members of each object sorted by key, and `/` escaped.
    static var options: IETF.RFC.`8259`.Encode.Options { IETF.RFC.`8259`.Encode.Options(sortKeys: true, escapeSlashes: true) }
}
