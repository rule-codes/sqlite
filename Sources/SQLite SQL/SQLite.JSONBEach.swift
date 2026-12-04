public import ISO_9075_Foundation
public import SQL

extension SQLite {
    public struct JSONBEach<
        Key: SQL.QueryRepresentable & SQL.QueryBindable,
        Value: SQL.QueryRepresentable & SQL.QueryBindable
    >: SQL.Table {
        public let key: Key.QueryOutput

        public let value: Value.QueryOutput
    }
}

extension SQLite.JSONBEach {
    public static var tableName: String { "jsonb_each" }

    public static var columns: TableColumns { TableColumns() }

    public static var _columnWidth: Int { 2 }

    static func select(from tableReference: ISO.`9075`.Fragment) -> SQL.SelectOf<Self> {
        var select = all.asSelect()
        select.tableReference = tableReference
        return select
    }
}

extension SQLite.JSONBEach: SQL.QueryRepresentable {
    public typealias QueryOutput = SQLite.JSONBEach
}

extension SQLite.JSONBEach: SQL.QueryDecodable {
    public init(decoder: inout some SQL.QueryDecoder & ~Escapable) throws(SQL.QueryDecodingError) {
        self.key = try Key(decoder: &decoder).queryOutput
        self.value = try Value(decoder: &decoder).queryOutput
    }
}

extension SQLite.JSONBEach: Sendable where Key.QueryOutput: Sendable, Value.QueryOutput: Sendable {}

extension SQLite.JSONBEach: Equatable where Key.QueryOutput: Equatable, Value.QueryOutput: Equatable {}
