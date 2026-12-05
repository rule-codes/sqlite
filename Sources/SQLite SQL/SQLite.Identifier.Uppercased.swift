public import ISO_9075_Foundation
public import IETF_RFC_4122
public import SQL

extension SQLite.Identifier {
    public struct Uppercased: SQL.Query.Representable, Sendable {
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.QueryRepresentable.queryOutput, a requirement the sql package names.
        public var queryOutput: IETF.RFC.`4122`.UUID

        public init(queryOutput: IETF.RFC.`4122`.UUID) {
            self.queryOutput = queryOutput
        }
    }
}

extension SQLite.Identifier.Uppercased: SQL.Query.Bindable {
    public var queryBinding: ISO.`9075`.Value { .text(String(queryOutput).uppercased()) }
}

extension SQLite.Identifier.Uppercased: SQL.Query.Decodable {
    public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
        let string = try String(decoder: &decoder)
        do {
            self.init(queryOutput: try IETF.RFC.`4122`.UUID(string))
        } catch {
            throw .dataCorrupted("\(string) as a UUID")
        }
    }
}

extension SQLite.Identifier.Uppercased: SQLite.Affinity.`Protocol` {
    public static var affinity: SQLite.Affinity { String.affinity }
}

extension IETF.RFC.`4122`.UUID {
    @available(*, deprecated, renamed: "SQLite.Identifier.Uppercased")
    public typealias UppercasedRepresentation = SQLite.Identifier.Uppercased
}
