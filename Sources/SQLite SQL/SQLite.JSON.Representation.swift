#if SQL
    internal import Byte
    public import ISO_9075_2
    internal import JSON
    internal import JSON_Standard_Library_Integration
    public import SQL

    extension SQLite.JSON {
        @frozen public struct Representation<QueryOutput: Codable>: Codable, SQL.Query.Representable {
            public var output: QueryOutput

            public init(output: QueryOutput) {
                self.output = output
            }
        }
    }

    extension SQLite.JSON.Representation: Equatable where QueryOutput: Equatable {}
    extension SQLite.JSON.Representation: Hashable where QueryOutput: Hashable {}
    extension SQLite.JSON.Representation: Sendable where QueryOutput: Sendable {}

    extension SQLite.JSON.Representation: SQL.Query.Bindable {
        public var parameter: ISO.`9075`.`2`.Value {
            do throws(Swift.EncodingError) {
                let value = IETF.RFC.`8259`.Value(try JSON::JSON(encoding: output))
                let units: [UInt8] = IETF.RFC.`8259`.Encode.encode(value, options: Self.options)
                return .text(String(decoding: units, as: UTF8.self))
            } catch {
                return .invalid(ISO.`9075`.`2`.Value.Failure(error))
            }
        }
    }

    extension SQLite.JSON.Representation: SQL.Query.Decodable {
        public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
            let text = try String(decoder: &decoder)
            do throws(Swift.DecodingError) {
                self.init(output: try JSON::JSON.decode(QueryOutput.self, from: [Byte](utf8: text)))
            } catch {
                throw .dataCorrupted("\(text) as JSON \(QueryOutput.self)")
            }
        }
    }

    extension SQLite.JSON.Representation {
        public static func _queryFragment(jsonEncoding fragment: ISO.`9075`.`2`.Fragment) -> ISO.`9075`.`2`.Fragment {
            "json(\(fragment))"
        }

        static var options: IETF.RFC.`8259`.Encode.Options { IETF.RFC.`8259`.Encode.Options(sortKeys: true, escapeSlashes: true) }
    }
#endif
