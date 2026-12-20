public import IETF_RFC_4122
public import ISO_9075
public import SQL

extension SQLite.Identifier {
    @frozen public struct Uppercased: SQL.Query.Representable, Sendable {
        public var output: IETF.RFC.`4122`.UUID

        public init(output: IETF.RFC.`4122`.UUID) {
            self.output = output
        }
    }
}

extension SQLite.Identifier.Uppercased: SQL.Query.Bindable {
    public var parameter: ISO.`9075`.Value { .text(String(output).uppercased()) }
}

extension SQLite.Identifier.Uppercased: SQL.Query.Decodable {
    public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
        let string = try String(decoder: &decoder)
        do {
            self.init(output: try IETF.RFC.`4122`.UUID(string))
        } catch {
            throw .dataCorrupted("\(string) as a UUID")
        }
    }
}

extension SQLite.Identifier.Uppercased: SQLite.Affinity.`Protocol` {
    public static var affinity: SQLite.Affinity { String.affinity }
}
