import Byte
public import ISO_9075_Call_Level_Interface
public import ISO_9075_Foundation
public import SQL
public import SQLite

extension SQLite.Row {
    /// Every row `sql` returns, each column by name.
    // swift-linter:disable:next compound identifier
    // REASON: the words of `ISO.9075.Connection.fetchAll` and `fetchOne`, the call-level interface's own fetches, which these mirror for SQL text.
    public static func fetchAll(
        _ connection: borrowing SQLite.Connection,
        sql: String,
        // swift-linter:disable:next existential parameter
        // REASON: the values of one statement differ in type (text, integers, reals, blobs), as the `?` of its text do.
        arguments: [any SQL.QueryBindable] = []
    ) throws(ISO.`9075`.Error) -> [SQLite.Row] {
        try connection.fetchAll(ISO.`9075`.Fragment(text: sql, arguments: arguments.map(\.queryBinding))) { row in SQLite.Row(row) }
    }

    /// The first row `sql` returns, or none.
    // swift-linter:disable:next compound identifier
    // REASON: the words of `ISO.9075.Connection.fetchAll` and `fetchOne`, the call-level interface's own fetches, which these mirror for SQL text.
    public static func fetchOne(
        _ connection: borrowing SQLite.Connection,
        sql: String,
        // swift-linter:disable:next existential parameter
        // REASON: the values of one statement differ in type (text, integers, reals, blobs), as the `?` of its text do.
        arguments: [any SQL.QueryBindable] = []
    ) throws(ISO.`9075`.Error) -> SQLite.Row? {
        try fetchAll(connection, sql: sql, arguments: arguments).first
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
    public subscript<Value: SQL.QueryDecodable>(_ name: String) -> Value {
        var decoder = SQLite.Row.Decoder(value: self[name])
        do throws(SQL.QueryDecodingError) {
            return try Value(decoder: &decoder)
        } catch {
            preconditionFailure("column \(name) is not a \(Value.self): \(error)")
        }
    }
}

extension SQLite.Row: CustomStringConvertible {
    /// The row as `[name:value …]`, each value as SQLite would quote it.
    public var description: String {
        "[" + zip(columns, databaseValues).map { "\($0):\(SQLite.Row.quoted($1))" }.joined(separator: " ") + "]"
    }

    package static func quoted(_ value: ISO.`9075`.Value) -> String {
        switch value {
        case .null: "NULL"
        case .bool(let flag): flag ? "1" : "0"
        case .int(let number): String(number)
        case .double(let number): String(number)
        case .text(let text): "'" + text.replacing("'", with: "''") + "'"
        case .blob(let bytes), .json(let bytes): "x'" + bytes.map { padded(String($0.bitPattern, radix: 16)) }.joined() + "'"
        default: "\(value)"
        }
    }

    /// `hex` with a leading zero, to two digits.
    private static func padded(_ hex: String) -> String {
        hex.count < 2 ? "0" + hex : hex
    }
}
