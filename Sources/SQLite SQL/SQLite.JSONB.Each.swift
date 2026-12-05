import ISO_9075_Foundation
public import SQL

extension SQLite.JSONB {
    public struct Each<
        Key: SQL.Query.Representable & SQL.Query.Bindable,
        Value: SQL.Query.Representable & SQL.Query.Bindable
    >: SQL.Table {
        public let key: Key.QueryOutput

        public let value: Value.QueryOutput
    }
}

extension SQLite.JSONB.Each {
    public static var tableName: String { "jsonb_each" }

    public static var columns: TableColumns { TableColumns() }

    public static var _columnWidth: Int { 2 }

    static func select(from tableReference: ISO.`9075`.Fragment) -> SQL.SelectOf<Self> {
        var select = all.select()
        select.tableReference = tableReference
        return select
    }
}

extension SQLite.JSONB.Each: SQL.Query.Representable {
    public typealias QueryOutput = SQLite.JSONB.Each
}

extension SQLite.JSONB.Each: SQL.Query.Decodable {
    public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
        self.key = try Key(decoder: &decoder).queryOutput
        self.value = try Value(decoder: &decoder).queryOutput
    }
}

extension SQLite.JSONB.Each: Sendable where Key.QueryOutput: Sendable, Value.QueryOutput: Sendable {}

extension SQLite.JSONB.Each: Equatable where Key.QueryOutput: Equatable, Value.QueryOutput: Equatable {}

extension SQLite {
    @available(*, deprecated, renamed: "JSONB.Each")
    public typealias JSONBEach<
        Key: SQL.QueryRepresentable & SQL.QueryBindable,
        Value: SQL.QueryRepresentable & SQL.QueryBindable
    > = JSONB.Each<Key, Value>
}
