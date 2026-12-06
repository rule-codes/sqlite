import Byte
public import ISO_9075_Call_Level_Interface
public import ISO_9075_Foundation
public import SQL
public import SQLite

extension SQLite.Row {
    // swift-linter:disable:next compound identifier
    // REASON: the words of `ISO.9075.Connection.fetchAll` and `fetchOne`, the call-level interface's own fetches, which these mirror for SQL text.
    /// Every row `sql` returns, each column by name.
    public static func fetchAll<each Argument: SQL.Query.Bindable>(
        _ connection: borrowing SQLite.Connection,
        sql: String,
        arguments: repeat each Argument
    ) throws(ISO.`9075`.Error) -> [SQLite.Row] {
        try connection.fetchAll(ISO.`9075`.Fragment(text: sql, binding: repeat each arguments)) { row in SQLite.Row(row) }
    }

    // swift-linter:disable:next compound identifier
    // REASON: the words of `ISO.9075.Connection.fetchAll` and `fetchOne`, the call-level interface's own fetches, which these mirror for SQL text.
    /// The first row `sql` returns, or none.
    public static func fetchOne<each Argument: SQL.Query.Bindable>(
        _ connection: borrowing SQLite.Connection,
        sql: String,
        arguments: repeat each Argument
    ) throws(ISO.`9075`.Error) -> SQLite.Row? {
        try fetchAll(connection, sql: sql, arguments: repeat each arguments).first
    }

    /// The row's column names, in order.
    public var columnNames: [String] { columns }

    /// The row's values, in column order.
    public var databaseValues: [ISO.`9075`.Value] {
        columns.indices.map { index in
            do throws(ISO.`9075`.Error) { return try value(at: index) } catch { return .null }
        }
    }

    /// The value of the column named `name`, or `.null` when the row has none by that name.
    public subscript(_ name: String) -> ISO.`9075`.Value {
        guard let index = columns.firstIndex(of: name) else { return .null }
        do throws(ISO.`9075`.Error) { return try value(at: index) } catch { return .null }
    }

    /// The value of the column named `name`, decoded as `Value`; a value of another type is a test's mistake and stops it.
    public subscript<Value: SQL.Query.Decodable>(_ name: String) -> Value {
        var decoder = SQLite.Row.Decoder(value: self[name])
        do throws(SQL.Query.Decoding.Error) {
            return try Value(decoder: &decoder)
        } catch {
            preconditionFailure("column \(name) is not a \(Value.self): \(error)")
        }
    }
}

extension SQLite.Row: CustomStringConvertible {
    /// The row as `[name:value …]`, each value as SQLite would quote it.
    public var description: String {
        var description = "["
        for (name, value) in zip(columns, databaseValues) {
            if description.count > 1 { description += " " }
            description += "\(name):\(SQLite.Row.quoted(value))"
        }
        return description + "]"
    }

    package static func quoted(_ value: ISO.`9075`.Value) -> String {
        switch value {
        case .null: "NULL"
        case .bool(let flag): flag ? "1" : "0"
        case .int(let number): String(number)
        case .double(let number): String(number)
        case .text(let text): "'" + text.replacing("'", with: "''") + "'"
        case .blob(let bytes), .json(let bytes): hexadecimal(bytes)
        default: "\(value)"
        }
    }

    /// `bytes` as an SQL blob literal, `x'…'`, two hexadecimal digits a byte.
    private static func hexadecimal(_ bytes: [Byte]) -> String {
        var literal = "x'"
        literal.reserveCapacity(bytes.count * 2 + 3)
        for byte in bytes { literal += padded(String(byte.bitPattern, radix: 16)) }
        return literal + "'"
    }

    /// `hex` with a leading zero, to two digits.
    private static func padded(_ hex: String) -> String {
        hex.count < 2 ? "0" + hex : hex
    }
}
