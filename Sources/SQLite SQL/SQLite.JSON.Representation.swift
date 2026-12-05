internal import Foundation
public import ISO_9075_Foundation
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
        // swift-linter:disable:next untyped throws
        // REASON: Foundation's JSONEncoder.encode throws an untyped error; the catch turns it into a value failure.
        do throws(any Swift.Error) {
            return .text(String(decoding: try Self.encoder.encode(queryOutput), as: UTF8.self))
        } catch {
            return .invalid(ISO.`9075`.Value.Failure(error))
        }
    }
}

extension SQLite.JSON.Representation: SQL.Query.Decodable {
    public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
        let text = try String(decoder: &decoder)
        do {
            self.init(queryOutput: try Self.decoder.decode(QueryOutput.self, from: Data(text.utf8)))
        } catch {
            throw .dataCorrupted("\(text) as JSON \(QueryOutput.self)")
        }
    }
}

extension SQLite.JSON.Representation {
    public static func _queryFragment(jsonEncoding queryFragment: ISO.`9075`.Fragment) -> ISO.`9075`.Fragment {
        "json(\(queryFragment))"
    }

    static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    static var decoder: JSONDecoder { JSONDecoder() }
}

extension SQLite {
    @available(*, deprecated, renamed: "JSON.Representation")
    public typealias JSONRepresentation<QueryOutput: Codable> = JSON.Representation<QueryOutput>
}
