public import Byte
public import ISO_9075_Foundation
public import IETF_RFC_4122
public import SQL
public import SQLite
public import Time

extension SQLite.Row {
    /// Decodes one value of a row, as a typed fetch decodes a column.
    public struct Decoder: SQL.Query.Decoder {
        let value: ISO.`9075`.Value

        public init(value: ISO.`9075`.Value) {
            self.value = value
        }
    }
}

extension SQLite.Row.Decoder {
    private func mismatch(_ expected: String) -> SQL.Query.Decoding.Error {
        .typeMismatch(expected: "\(expected), found \(value)")
    }

    public mutating func decode(_ columnType: [Byte].Type) throws(SQL.Query.Decoding.Error) -> [Byte]? {
        switch value {
        case .null: nil
        case .blob(let bytes), .json(let bytes): bytes
        default: throw mismatch("[Byte]")
        }
    }

    public mutating func decode(_ columnType: Double.Type) throws(SQL.Query.Decoding.Error) -> Double? {
        switch value {
        case .null: nil
        case .double(let number): number
        case .int(let number): Double(number)
        default: throw mismatch("Double")
        }
    }

    public mutating func decode(_ columnType: Int64.Type) throws(SQL.Query.Decoding.Error) -> Int64? {
        switch value {
        case .null: nil
        case .int(let number): number
        case .bool(let flag): flag ? 1 : 0
        default: throw mismatch("Int64")
        }
    }

    public mutating func decode(_ columnType: UInt64.Type) throws(SQL.Query.Decoding.Error) -> UInt64? {
        try decode(Int64.self).map { UInt64(bitPattern: $0) }
    }

    public mutating func decode(_ columnType: String.Type) throws(SQL.Query.Decoding.Error) -> String? {
        switch value {
        case .null: nil
        case .text(let text), .decimal(let text): text
        default: throw mismatch("String")
        }
    }

    public mutating func decode(_ columnType: Bool.Type) throws(SQL.Query.Decoding.Error) -> Bool? {
        switch value {
        case .bool(let flag): flag
        default: try decode(Int64.self).map { $0 != 0 }
        }
    }

    public mutating func decode(_ columnType: Time.Instant.Type) throws(SQL.Query.Decoding.Error) -> Time.Instant? {
        switch value {
        case .null: nil
        case .timestamp(let instant): instant
        default: throw mismatch("Time.Instant")
        }
    }

    public mutating func decode(_ columnType: IETF.RFC.`4122`.UUID.Type) throws(SQL.Query.Decoding.Error) -> IETF.RFC.`4122`.UUID? {
        switch value {
        case .null: nil
        case .uuid(let uuid): uuid
        default: throw mismatch("RFC_4122.UUID")
        }
    }

    public mutating func decode<Column: _TableColumnExpression>(
        _ column: Column
    ) throws(SQL.Query.Decoding.Error) -> Column.Value.QueryOutput? {
        try decode(Column.Value.self)
    }
}
