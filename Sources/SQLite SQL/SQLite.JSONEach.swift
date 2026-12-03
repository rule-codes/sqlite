public import ISO_9075_Foundation
public import SQL

extension SQL.QueryExpression where QueryValue: _AnyJSONRepresentable & _JSONArrayRepresentation {
    public func jsonEach<Element: SQL.Table & Codable>()
        -> SQL.SelectOf<SQLite.JSONEach<Int, SQLite.JSONRepresentation<Element>>>
    where QueryValue._ElementRepresentation: _JSONObjectRepresentation<Element> {
        SQLite.JSONEach.select(from: "json_each(\(argumentFragment))")
    }

    public func jsonEach() -> SQL.SelectOf<SQLite.JSONEach<Int, QueryValue._Element>>
    where QueryValue._Element: SQL.QueryRepresentable & SQL.QueryBindable {
        SQLite.JSONEach.select(from: "json_each(\(argumentFragment))")
    }
}

extension SQL.QueryExpression
where QueryValue: _AnyJSONRepresentable & _JSONDictionaryRepresentation {
    public func jsonEach<Element: SQL.Table & Codable>()
        -> SQL.SelectOf<SQLite.JSONEach<QueryValue._Key, SQLite.JSONRepresentation<Element>>>
    where
        QueryValue._Key: SQL.QueryBindable,
        QueryValue._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        SQLite.JSONEach.select(from: "json_each(\(argumentFragment))")
    }

    public func jsonEach() -> SQL.SelectOf<SQLite.JSONEach<QueryValue._Key, QueryValue._Value>>
    where QueryValue._Key: SQL.QueryBindable, QueryValue._Value: SQL.QueryRepresentable & SQL.QueryBindable {
        SQLite.JSONEach.select(from: "json_each(\(argumentFragment))")
    }
}

extension SQL.QueryExpression
where
    QueryValue: SQL::_OptionalProtocol,
    QueryValue.Wrapped: _JSONArrayRepresentation
{
    public func jsonEach<Element: SQL.Table & Codable>()
        -> SQL.SelectOf<SQLite.JSONEach<Int, SQLite.JSONRepresentation<Element>>>
    where QueryValue.Wrapped._ElementRepresentation: _JSONObjectRepresentation<Element> {
        SQLite.JSONEach.select(from: "json_each(\(argumentFragment))")
    }

    public func jsonEach() -> SQL.SelectOf<SQLite.JSONEach<Int, QueryValue.Wrapped._Element>>
    where QueryValue.Wrapped._Element: SQL.QueryRepresentable & SQL.QueryBindable {
        SQLite.JSONEach.select(from: "json_each(\(argumentFragment))")
    }
}

extension SQL.QueryExpression
where
    QueryValue: SQL::_OptionalProtocol,
    QueryValue.Wrapped: _JSONDictionaryRepresentation
{
    public func jsonEach<Element: SQL.Table & Codable>()
        -> SQL.SelectOf<SQLite.JSONEach<QueryValue.Wrapped._Key, SQLite.JSONRepresentation<Element>>>
    where
        QueryValue.Wrapped._Key: SQL.QueryBindable,
        QueryValue.Wrapped._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        SQLite.JSONEach.select(from: "json_each(\(argumentFragment))")
    }

    public func jsonEach()
        -> SQL.SelectOf<SQLite.JSONEach<QueryValue.Wrapped._Key, QueryValue.Wrapped._Value>>
    where
        QueryValue.Wrapped._Key: SQL.QueryBindable,
        QueryValue.Wrapped._Value: SQL.QueryRepresentable & SQL.QueryBindable
    {
        SQLite.JSONEach.select(from: "json_each(\(argumentFragment))")
    }
}

extension SQL.QueryExpression where QueryValue: _AnyJSONRepresentable {
    public func jsonEach<Context, Member: _JSONArrayRepresentation, Element: SQL.Table & Codable>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSONEach<Int, SQLite.JSONRepresentation<Element>>>
    where Member._ElementRepresentation: _JSONObjectRepresentation<Element> {
        SQLite.JSONEach.select(from: jsonEachFragment(path))
    }

    public func jsonEach<Context, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSONEach<Int, Member._Element>>
    where Member._Element: SQL.QueryRepresentable & SQL.QueryBindable {
        SQLite.JSONEach.select(from: jsonEachFragment(path))
    }

    public func jsonEach<Context, Member: _JSONDictionaryRepresentation, Element: SQL.Table & Codable>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSONEach<Member._Key, SQLite.JSONRepresentation<Element>>>
    where
        Member._Key: SQL.QueryBindable,
        Member._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        SQLite.JSONEach.select(from: jsonEachFragment(path))
    }

    public func jsonEach<Context, Member: _JSONDictionaryRepresentation>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSONEach<Member._Key, Member._Value>>
    where Member._Key: SQL.QueryBindable, Member._Value: SQL.QueryRepresentable & SQL.QueryBindable {
        SQLite.JSONEach.select(from: jsonEachFragment(path))
    }
}

extension SQL.QueryExpression where QueryValue: _AnyJSONRepresentable & _JSONArrayRepresentation {
    public func jsonbEach<Element: SQL.Table & Codable>()
        -> SQL.SelectOf<SQLite.JSONBEach<Int, SQLite.JSONBRepresentation<Element>>>
    where QueryValue._ElementRepresentation: _JSONObjectRepresentation<Element> {
        SQLite.JSONBEach.select(from: "jsonb_each(\(argumentFragment))")
    }

    public func jsonbEach() -> SQL.SelectOf<SQLite.JSONBEach<Int, QueryValue._Element>>
    where QueryValue._Element: SQL.QueryRepresentable & SQL.QueryBindable {
        SQLite.JSONBEach.select(from: "jsonb_each(\(argumentFragment))")
    }
}

extension SQL.QueryExpression
where QueryValue: _AnyJSONRepresentable & _JSONDictionaryRepresentation {
    public func jsonbEach<Element: SQL.Table & Codable>()
        -> SQL.SelectOf<SQLite.JSONBEach<QueryValue._Key, SQLite.JSONBRepresentation<Element>>>
    where
        QueryValue._Key: SQL.QueryBindable,
        QueryValue._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        SQLite.JSONBEach.select(from: "jsonb_each(\(argumentFragment))")
    }

    public func jsonbEach() -> SQL.SelectOf<SQLite.JSONBEach<QueryValue._Key, QueryValue._Value>>
    where QueryValue._Key: SQL.QueryBindable, QueryValue._Value: SQL.QueryRepresentable & SQL.QueryBindable {
        SQLite.JSONBEach.select(from: "jsonb_each(\(argumentFragment))")
    }
}

extension SQL.QueryExpression
where
    QueryValue: SQL::_OptionalProtocol,
    QueryValue.Wrapped: _JSONArrayRepresentation
{
    public func jsonbEach<Element: SQL.Table & Codable>()
        -> SQL.SelectOf<SQLite.JSONBEach<Int, SQLite.JSONBRepresentation<Element>>>
    where QueryValue.Wrapped._ElementRepresentation: _JSONObjectRepresentation<Element> {
        SQLite.JSONBEach.select(from: "jsonb_each(\(argumentFragment))")
    }

    public func jsonbEach() -> SQL.SelectOf<SQLite.JSONBEach<Int, QueryValue.Wrapped._Element>>
    where QueryValue.Wrapped._Element: SQL.QueryRepresentable & SQL.QueryBindable {
        SQLite.JSONBEach.select(from: "jsonb_each(\(argumentFragment))")
    }
}

extension SQL.QueryExpression
where
    QueryValue: SQL::_OptionalProtocol,
    QueryValue.Wrapped: _JSONDictionaryRepresentation
{
    public func jsonbEach<Element: SQL.Table & Codable>()
        -> SQL.SelectOf<SQLite.JSONBEach<QueryValue.Wrapped._Key, SQLite.JSONBRepresentation<Element>>>
    where
        QueryValue.Wrapped._Key: SQL.QueryBindable,
        QueryValue.Wrapped._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        SQLite.JSONBEach.select(from: "jsonb_each(\(argumentFragment))")
    }

    public func jsonbEach()
        -> SQL.SelectOf<SQLite.JSONBEach<QueryValue.Wrapped._Key, QueryValue.Wrapped._Value>>
    where
        QueryValue.Wrapped._Key: SQL.QueryBindable,
        QueryValue.Wrapped._Value: SQL.QueryRepresentable & SQL.QueryBindable
    {
        SQLite.JSONBEach.select(from: "jsonb_each(\(argumentFragment))")
    }
}

extension SQL.QueryExpression where QueryValue: _AnyJSONRepresentable {
    public func jsonbEach<Context, Member: _JSONArrayRepresentation, Element: SQL.Table & Codable>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSONBEach<Int, SQLite.JSONBRepresentation<Element>>>
    where Member._ElementRepresentation: _JSONObjectRepresentation<Element> {
        SQLite.JSONBEach.select(from: jsonbEachFragment(path))
    }

    public func jsonbEach<Context, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSONBEach<Int, Member._Element>>
    where Member._Element: SQL.QueryRepresentable & SQL.QueryBindable {
        SQLite.JSONBEach.select(from: jsonbEachFragment(path))
    }

    public func jsonbEach<Context, Member: _JSONDictionaryRepresentation, Element: SQL.Table & Codable>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSONBEach<Member._Key, SQLite.JSONBRepresentation<Element>>>
    where
        Member._Key: SQL.QueryBindable,
        Member._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        SQLite.JSONBEach.select(from: jsonbEachFragment(path))
    }

    public func jsonbEach<Context, Member: _JSONDictionaryRepresentation>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSONBEach<Member._Key, Member._Value>>
    where Member._Key: SQL.QueryBindable, Member._Value: SQL.QueryRepresentable & SQL.QueryBindable {
        SQLite.JSONBEach.select(from: jsonbEachFragment(path))
    }
}

extension SQLite {
    public struct JSONEach<
        Key: SQL.QueryRepresentable & SQL.QueryBindable,
        Value: SQL.QueryRepresentable & SQL.QueryBindable
    >: SQL.Table {
        public static var tableName: String { "json_each" }

        public static var columns: TableColumns { TableColumns() }

        public static var _columnWidth: Int { 2 }

        public let key: Key.QueryOutput

        public let value: Value.QueryOutput

        fileprivate static func select(from tableReference: ISO.`9075`.Fragment) -> SQL.SelectOf<JSONEach> {
            var select = all.asSelect()
            select.tableReference = tableReference
            return select
        }

        public struct TableColumns: SQL.TableDefinition, Sendable {
            public typealias QueryValue = JSONEach

            public static var allColumns: [SQL.Column<QueryValue>] {
                TableColumns().key._columns + TableColumns().value._columns
            }

            public static var writableColumns: [SQL.Column<QueryValue>] { [] }

            public var key: SQL.GeneratedColumn<JSONEach, Key> {
                SQL.GeneratedColumn("key", keyPath: \JSONEach.key)
            }

            public var value: SQL.GeneratedColumn<JSONEach, Value> {
                SQL.GeneratedColumn("value", keyPath: \JSONEach.value)
            }
        }

        public struct Selection: SQL.TableExpression {
            public typealias QueryValue = JSONEach

            public let allColumns: [ISO.`9075`.Fragment]

            public init(allColumns: [ISO.`9075`.Fragment]) {
                self.allColumns = allColumns
            }
        }
    }
}

extension SQLite.JSONEach: SQL.QueryRepresentable {
    public typealias QueryOutput = SQLite.JSONEach
}

extension SQLite.JSONEach: SQL.QueryDecodable {
    public init(decoder: inout some SQL.QueryDecoder & ~Escapable) throws(SQL.QueryDecodingError) {
        self.key = try Key(decoder: &decoder).queryOutput
        self.value = try Value(decoder: &decoder).queryOutput
    }
}

extension SQLite.JSONEach: Sendable where Key.QueryOutput: Sendable, Value.QueryOutput: Sendable {}

extension SQLite.JSONEach: Equatable where Key.QueryOutput: Equatable, Value.QueryOutput: Equatable {}

extension SQLite {
    public struct JSONBEach<
        Key: SQL.QueryRepresentable & SQL.QueryBindable,
        Value: SQL.QueryRepresentable & SQL.QueryBindable
    >: SQL.Table {
        public static var tableName: String { "jsonb_each" }

        public static var columns: TableColumns { TableColumns() }

        public static var _columnWidth: Int { 2 }

        public let key: Key.QueryOutput

        public let value: Value.QueryOutput

        fileprivate static func select(from tableReference: ISO.`9075`.Fragment) -> SQL.SelectOf<JSONBEach> {
            var select = all.asSelect()
            select.tableReference = tableReference
            return select
        }

        public struct TableColumns: SQL.TableDefinition, Sendable {
            public typealias QueryValue = JSONBEach

            public static var allColumns: [SQL.Column<QueryValue>] {
                TableColumns().key._columns + TableColumns().value._columns
            }

            public static var writableColumns: [SQL.Column<QueryValue>] { [] }

            public var key: SQL.GeneratedColumn<JSONBEach, Key> {
                SQL.GeneratedColumn("key", keyPath: \JSONBEach.key)
            }

            public var value: SQL.GeneratedColumn<JSONBEach, Value> {
                SQL.GeneratedColumn("value", keyPath: \JSONBEach.value)
            }
        }

        public struct Selection: SQL.TableExpression {
            public typealias QueryValue = JSONBEach

            public let allColumns: [ISO.`9075`.Fragment]

            public init(allColumns: [ISO.`9075`.Fragment]) {
                self.allColumns = allColumns
            }
        }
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

extension SQL.QueryExpression {
    fileprivate var argumentFragment: ISO.`9075`.Fragment {
        $_isSelecting.withValue(false) { queryFragment }
    }

    fileprivate func jsonEachFragment<Root, Context, Member>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, Root>, SQLite.JSONPath<Context, Member>>
    ) -> ISO.`9075`.Fragment {
        eachFragment("json_each", path)
    }

    fileprivate func jsonbEachFragment<Root, Context, Member>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, Root>, SQLite.JSONPath<Context, Member>>
    ) -> ISO.`9075`.Fragment {
        eachFragment("jsonb_each", path)
    }

    private func eachFragment<Root, Context, Member>(
        _ function: ISO.`9075`.Fragment,
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, Root>, SQLite.JSONPath<Context, Member>>
    ) -> ISO.`9075`.Fragment {
        """
        \(function)(\
        \(argumentFragment), \
        \(text: SQLite.JSONPath()[keyPath: path].pathString)\
        )
        """
    }
}
