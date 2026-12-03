internal import Foundation
public import ISO_9075_Foundation
public import SQL

extension SQLite {
    public struct JSONRepresentation<QueryOutput: Codable>: Codable, SQL.QueryRepresentable {
        public var queryOutput: QueryOutput

        public init(queryOutput: QueryOutput) {
            self.queryOutput = queryOutput
        }

        public static func _queryFragment(jsonEncoding queryFragment: ISO.`9075`.Fragment) -> ISO.`9075`.Fragment {
            "json(\(queryFragment))"
        }
    }
}

extension SQLite.JSONRepresentation: Equatable where QueryOutput: Equatable {}
extension SQLite.JSONRepresentation: Hashable where QueryOutput: Hashable {}
extension SQLite.JSONRepresentation: Sendable where QueryOutput: Sendable {}

extension SQLite.JSONRepresentation: SQL.QueryBindable {
    public var queryBinding: ISO.`9075`.Value {
        do {
            return .text(String(decoding: try Self.encoder.encode(queryOutput), as: UTF8.self))
        } catch {
            return .invalid(ISO.`9075`.Value.Failure(error))
        }
    }
}

extension SQLite.JSONRepresentation: SQL.QueryDecodable {
    public init(decoder: inout some SQL.QueryDecoder & ~Escapable) throws(SQL.QueryDecodingError) {
        let text = try String(decoder: &decoder)
        do {
            self.init(queryOutput: try Self.decoder.decode(QueryOutput.self, from: Data(text.utf8)))
        } catch {
            throw .dataCorrupted("\(text) as JSON \(QueryOutput.self)")
        }
    }
}

extension SQLite.JSONRepresentation {
    static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    static var decoder: JSONDecoder { JSONDecoder() }
}
