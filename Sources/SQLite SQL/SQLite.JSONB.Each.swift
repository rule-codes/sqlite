#if SQL
    import ISO_9075_2
    public import SQL

    extension SQLite.JSONB {
        @frozen
        public struct Each<
            Key: SQL.Query.Representable & SQL.Query.Bindable,
            Value: SQL.Query.Representable & SQL.Query.Bindable
        >: SQL.Table {
            public let key: Key.QueryOutput

            public let value: Value.QueryOutput
        }
    }

    extension SQLite.JSONB.Each {
        public static var primary: SQL.Primary { SQL.Primary(name: "jsonb_each") }

        public static var columns: Columns { Columns() }

        public static var _columnWidth: Cardinal { 2 }

        static func select(from tableReference: ISO.`9075`.`2`.Fragment) -> SQL.SelectOf<Self> {
            var select = all.select()
            select.tableReference = "\(tableReference) AS \(quote: primary.name)"
            return select
        }
    }

    extension SQLite.JSONB.Each: SQL.Query.Representable {
        public typealias QueryOutput = SQLite.JSONB.Each
    }

    extension SQLite.JSONB.Each: SQL.Query.Decodable {
        public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
            self.key = try Key(decoder: &decoder).output
            self.value = try Value(decoder: &decoder).output
        }
    }

    extension SQLite.JSONB.Each: Sendable where Key.QueryOutput: Sendable, Value.QueryOutput: Sendable {}

    extension SQLite.JSONB.Each: Equatable where Key.QueryOutput: Equatable, Value.QueryOutput: Equatable {}
#endif
