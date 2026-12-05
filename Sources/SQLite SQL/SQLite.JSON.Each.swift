import ISO_9075_Foundation
public import SQL

extension SQL.Query.Expression where QueryValue: _AnyJSONRepresentable & _JSONArrayRepresentation {
    public func json<Element: SQL.Table & Codable>(
        each _: SQLite.JSON.Root
    ) -> SQL.SelectOf<SQLite.JSON.Each<Int, SQLite.JSON.Representation<Element>>>
    where QueryValue._ElementRepresentation: _JSONObjectRepresentation<Element> {
        SQLite.JSON.Each.select(from: "json_each(\(argumentFragment))")
    }

    @available(*, deprecated, message: "rewrite: $0.json(each: .root)")
    public func jsonEach<Element: SQL.Table & Codable>()
        -> SQL.SelectOf<SQLite.JSON.Each<Int, SQLite.JSON.Representation<Element>>>
    where QueryValue._ElementRepresentation: _JSONObjectRepresentation<Element> {
        self.json(each: .root)
    }

    public func json(
        each _: SQLite.JSON.Root
    ) -> SQL.SelectOf<SQLite.JSON.Each<Int, QueryValue._Element>>
    where QueryValue._Element: SQL.Query.Representable & SQL.Query.Bindable {
        SQLite.JSON.Each.select(from: "json_each(\(argumentFragment))")
    }

    @available(*, deprecated, message: "rewrite: $0.json(each: .root)")
    public func jsonEach() -> SQL.SelectOf<SQLite.JSON.Each<Int, QueryValue._Element>>
    where QueryValue._Element: SQL.QueryRepresentable & SQL.QueryBindable {
        self.json(each: .root)
    }
}

extension SQL.Query.Expression
where QueryValue: _AnyJSONRepresentable & _JSONDictionaryRepresentation {
    public func json<Element: SQL.Table & Codable>(
        each _: SQLite.JSON.Root
    ) -> SQL.SelectOf<SQLite.JSON.Each<QueryValue._Key, SQLite.JSON.Representation<Element>>>
    where
        QueryValue._Key: SQL.Query.Bindable,
        QueryValue._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        SQLite.JSON.Each.select(from: "json_each(\(argumentFragment))")
    }

    @available(*, deprecated, message: "rewrite: $0.json(each: .root)")
    public func jsonEach<Element: SQL.Table & Codable>()
        -> SQL.SelectOf<SQLite.JSON.Each<QueryValue._Key, SQLite.JSON.Representation<Element>>>
    where
        QueryValue._Key: SQL.QueryBindable,
        QueryValue._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        self.json(each: .root)
    }

    public func json(
        each _: SQLite.JSON.Root
    ) -> SQL.SelectOf<SQLite.JSON.Each<QueryValue._Key, QueryValue._Value>>
    where QueryValue._Key: SQL.Query.Bindable, QueryValue._Value: SQL.Query.Representable & SQL.Query.Bindable {
        SQLite.JSON.Each.select(from: "json_each(\(argumentFragment))")
    }

    @available(*, deprecated, message: "rewrite: $0.json(each: .root)")
    public func jsonEach() -> SQL.SelectOf<SQLite.JSON.Each<QueryValue._Key, QueryValue._Value>>
    where QueryValue._Key: SQL.QueryBindable, QueryValue._Value: SQL.QueryRepresentable & SQL.QueryBindable {
        self.json(each: .root)
    }
}

extension SQL.Query.Expression
where
    QueryValue: SQL::_OptionalProtocol,
    QueryValue.Wrapped: _JSONArrayRepresentation
{
    public func json<Element: SQL.Table & Codable>(
        each _: SQLite.JSON.Root
    ) -> SQL.SelectOf<SQLite.JSON.Each<Int, SQLite.JSON.Representation<Element>>>
    where QueryValue.Wrapped._ElementRepresentation: _JSONObjectRepresentation<Element> {
        SQLite.JSON.Each.select(from: "json_each(\(argumentFragment))")
    }

    @available(*, deprecated, message: "rewrite: $0.json(each: .root)")
    public func jsonEach<Element: SQL.Table & Codable>()
        -> SQL.SelectOf<SQLite.JSON.Each<Int, SQLite.JSON.Representation<Element>>>
    where QueryValue.Wrapped._ElementRepresentation: _JSONObjectRepresentation<Element> {
        self.json(each: .root)
    }

    public func json(
        each _: SQLite.JSON.Root
    ) -> SQL.SelectOf<SQLite.JSON.Each<Int, QueryValue.Wrapped._Element>>
    where QueryValue.Wrapped._Element: SQL.Query.Representable & SQL.Query.Bindable {
        SQLite.JSON.Each.select(from: "json_each(\(argumentFragment))")
    }

    @available(*, deprecated, message: "rewrite: $0.json(each: .root)")
    public func jsonEach() -> SQL.SelectOf<SQLite.JSON.Each<Int, QueryValue.Wrapped._Element>>
    where QueryValue.Wrapped._Element: SQL.QueryRepresentable & SQL.QueryBindable {
        self.json(each: .root)
    }
}

extension SQL.Query.Expression
where
    QueryValue: SQL::_OptionalProtocol,
    QueryValue.Wrapped: _JSONDictionaryRepresentation
{
    public func json<Element: SQL.Table & Codable>(
        each _: SQLite.JSON.Root
    ) -> SQL.SelectOf<SQLite.JSON.Each<QueryValue.Wrapped._Key, SQLite.JSON.Representation<Element>>>
    where
        QueryValue.Wrapped._Key: SQL.Query.Bindable,
        QueryValue.Wrapped._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        SQLite.JSON.Each.select(from: "json_each(\(argumentFragment))")
    }

    @available(*, deprecated, message: "rewrite: $0.json(each: .root)")
    public func jsonEach<Element: SQL.Table & Codable>()
        -> SQL.SelectOf<SQLite.JSON.Each<QueryValue.Wrapped._Key, SQLite.JSON.Representation<Element>>>
    where
        QueryValue.Wrapped._Key: SQL.QueryBindable,
        QueryValue.Wrapped._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        self.json(each: .root)
    }

    public func json(
        each _: SQLite.JSON.Root
    ) -> SQL.SelectOf<SQLite.JSON.Each<QueryValue.Wrapped._Key, QueryValue.Wrapped._Value>>
    where
        QueryValue.Wrapped._Key: SQL.Query.Bindable,
        QueryValue.Wrapped._Value: SQL.Query.Representable & SQL.Query.Bindable
    {
        SQLite.JSON.Each.select(from: "json_each(\(argumentFragment))")
    }

    @available(*, deprecated, message: "rewrite: $0.json(each: .root)")
    public func jsonEach()
        -> SQL.SelectOf<SQLite.JSON.Each<QueryValue.Wrapped._Key, QueryValue.Wrapped._Value>>
    where
        QueryValue.Wrapped._Key: SQL.QueryBindable,
        QueryValue.Wrapped._Value: SQL.QueryRepresentable & SQL.QueryBindable
    {
        self.json(each: .root)
    }
}

extension SQL.Query.Expression where QueryValue: _AnyJSONRepresentable {
    public func json<Context, Member: _JSONArrayRepresentation, Element: SQL.Table & Codable>(
        each path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSON.Each<Int, SQLite.JSON.Representation<Element>>>
    where Member._ElementRepresentation: _JSONObjectRepresentation<Element> {
        SQLite.JSON.Each.select(from: jsonEachFragment(path))
    }

    @available(*, deprecated, renamed: "json(each:)")
    public func jsonEach<Context, Member: _JSONArrayRepresentation, Element: SQL.Table & Codable>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSON.Each<Int, SQLite.JSON.Representation<Element>>>
    where Member._ElementRepresentation: _JSONObjectRepresentation<Element> {
        self.json(each: path)
    }

    public func json<Context, Member: _JSONArrayRepresentation>(
        each path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSON.Each<Int, Member._Element>>
    where Member._Element: SQL.Query.Representable & SQL.Query.Bindable {
        SQLite.JSON.Each.select(from: jsonEachFragment(path))
    }

    @available(*, deprecated, renamed: "json(each:)")
    public func jsonEach<Context, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSON.Each<Int, Member._Element>>
    where Member._Element: SQL.QueryRepresentable & SQL.QueryBindable {
        self.json(each: path)
    }

    public func json<Context, Member: _JSONDictionaryRepresentation, Element: SQL.Table & Codable>(
        each path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSON.Each<Member._Key, SQLite.JSON.Representation<Element>>>
    where
        Member._Key: SQL.Query.Bindable,
        Member._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        SQLite.JSON.Each.select(from: jsonEachFragment(path))
    }

    @available(*, deprecated, renamed: "json(each:)")
    public func jsonEach<Context, Member: _JSONDictionaryRepresentation, Element: SQL.Table & Codable>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSON.Each<Member._Key, SQLite.JSON.Representation<Element>>>
    where
        Member._Key: SQL.QueryBindable,
        Member._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        self.json(each: path)
    }

    public func json<Context, Member: _JSONDictionaryRepresentation>(
        each path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSON.Each<Member._Key, Member._Value>>
    where Member._Key: SQL.Query.Bindable, Member._Value: SQL.Query.Representable & SQL.Query.Bindable {
        SQLite.JSON.Each.select(from: jsonEachFragment(path))
    }

    @available(*, deprecated, renamed: "json(each:)")
    public func jsonEach<Context, Member: _JSONDictionaryRepresentation>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSON.Each<Member._Key, Member._Value>>
    where Member._Key: SQL.QueryBindable, Member._Value: SQL.QueryRepresentable & SQL.QueryBindable {
        self.json(each: path)
    }
}

extension SQL.Query.Expression where QueryValue: _AnyJSONRepresentable & _JSONArrayRepresentation {
    public func jsonb<Element: SQL.Table & Codable>(
        each _: SQLite.JSON.Root
    ) -> SQL.SelectOf<SQLite.JSONB.Each<Int, SQLite.JSONB.Representation<Element>>>
    where QueryValue._ElementRepresentation: _JSONObjectRepresentation<Element> {
        SQLite.JSONB.Each.select(from: "jsonb_each(\(argumentFragment))")
    }

    @available(*, deprecated, message: "rewrite: $0.jsonb(each: .root)")
    public func jsonbEach<Element: SQL.Table & Codable>()
        -> SQL.SelectOf<SQLite.JSONB.Each<Int, SQLite.JSONB.Representation<Element>>>
    where QueryValue._ElementRepresentation: _JSONObjectRepresentation<Element> {
        self.jsonb(each: .root)
    }

    public func jsonb(
        each _: SQLite.JSON.Root
    ) -> SQL.SelectOf<SQLite.JSONB.Each<Int, QueryValue._Element>>
    where QueryValue._Element: SQL.Query.Representable & SQL.Query.Bindable {
        SQLite.JSONB.Each.select(from: "jsonb_each(\(argumentFragment))")
    }

    @available(*, deprecated, message: "rewrite: $0.jsonb(each: .root)")
    public func jsonbEach() -> SQL.SelectOf<SQLite.JSONB.Each<Int, QueryValue._Element>>
    where QueryValue._Element: SQL.QueryRepresentable & SQL.QueryBindable {
        self.jsonb(each: .root)
    }
}

extension SQL.Query.Expression
where QueryValue: _AnyJSONRepresentable & _JSONDictionaryRepresentation {
    public func jsonb<Element: SQL.Table & Codable>(
        each _: SQLite.JSON.Root
    ) -> SQL.SelectOf<SQLite.JSONB.Each<QueryValue._Key, SQLite.JSONB.Representation<Element>>>
    where
        QueryValue._Key: SQL.Query.Bindable,
        QueryValue._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        SQLite.JSONB.Each.select(from: "jsonb_each(\(argumentFragment))")
    }

    @available(*, deprecated, message: "rewrite: $0.jsonb(each: .root)")
    public func jsonbEach<Element: SQL.Table & Codable>()
        -> SQL.SelectOf<SQLite.JSONB.Each<QueryValue._Key, SQLite.JSONB.Representation<Element>>>
    where
        QueryValue._Key: SQL.QueryBindable,
        QueryValue._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        self.jsonb(each: .root)
    }

    public func jsonb(
        each _: SQLite.JSON.Root
    ) -> SQL.SelectOf<SQLite.JSONB.Each<QueryValue._Key, QueryValue._Value>>
    where QueryValue._Key: SQL.Query.Bindable, QueryValue._Value: SQL.Query.Representable & SQL.Query.Bindable {
        SQLite.JSONB.Each.select(from: "jsonb_each(\(argumentFragment))")
    }

    @available(*, deprecated, message: "rewrite: $0.jsonb(each: .root)")
    public func jsonbEach() -> SQL.SelectOf<SQLite.JSONB.Each<QueryValue._Key, QueryValue._Value>>
    where QueryValue._Key: SQL.QueryBindable, QueryValue._Value: SQL.QueryRepresentable & SQL.QueryBindable {
        self.jsonb(each: .root)
    }
}

extension SQL.Query.Expression
where
    QueryValue: SQL::_OptionalProtocol,
    QueryValue.Wrapped: _JSONArrayRepresentation
{
    public func jsonb<Element: SQL.Table & Codable>(
        each _: SQLite.JSON.Root
    ) -> SQL.SelectOf<SQLite.JSONB.Each<Int, SQLite.JSONB.Representation<Element>>>
    where QueryValue.Wrapped._ElementRepresentation: _JSONObjectRepresentation<Element> {
        SQLite.JSONB.Each.select(from: "jsonb_each(\(argumentFragment))")
    }

    @available(*, deprecated, message: "rewrite: $0.jsonb(each: .root)")
    public func jsonbEach<Element: SQL.Table & Codable>()
        -> SQL.SelectOf<SQLite.JSONB.Each<Int, SQLite.JSONB.Representation<Element>>>
    where QueryValue.Wrapped._ElementRepresentation: _JSONObjectRepresentation<Element> {
        self.jsonb(each: .root)
    }

    public func jsonb(
        each _: SQLite.JSON.Root
    ) -> SQL.SelectOf<SQLite.JSONB.Each<Int, QueryValue.Wrapped._Element>>
    where QueryValue.Wrapped._Element: SQL.Query.Representable & SQL.Query.Bindable {
        SQLite.JSONB.Each.select(from: "jsonb_each(\(argumentFragment))")
    }

    @available(*, deprecated, message: "rewrite: $0.jsonb(each: .root)")
    public func jsonbEach() -> SQL.SelectOf<SQLite.JSONB.Each<Int, QueryValue.Wrapped._Element>>
    where QueryValue.Wrapped._Element: SQL.QueryRepresentable & SQL.QueryBindable {
        self.jsonb(each: .root)
    }
}

extension SQL.Query.Expression
where
    QueryValue: SQL::_OptionalProtocol,
    QueryValue.Wrapped: _JSONDictionaryRepresentation
{
    public func jsonb<Element: SQL.Table & Codable>(
        each _: SQLite.JSON.Root
    ) -> SQL.SelectOf<SQLite.JSONB.Each<QueryValue.Wrapped._Key, SQLite.JSONB.Representation<Element>>>
    where
        QueryValue.Wrapped._Key: SQL.Query.Bindable,
        QueryValue.Wrapped._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        SQLite.JSONB.Each.select(from: "jsonb_each(\(argumentFragment))")
    }

    @available(*, deprecated, message: "rewrite: $0.jsonb(each: .root)")
    public func jsonbEach<Element: SQL.Table & Codable>()
        -> SQL.SelectOf<SQLite.JSONB.Each<QueryValue.Wrapped._Key, SQLite.JSONB.Representation<Element>>>
    where
        QueryValue.Wrapped._Key: SQL.QueryBindable,
        QueryValue.Wrapped._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        self.jsonb(each: .root)
    }

    public func jsonb(
        each _: SQLite.JSON.Root
    ) -> SQL.SelectOf<SQLite.JSONB.Each<QueryValue.Wrapped._Key, QueryValue.Wrapped._Value>>
    where
        QueryValue.Wrapped._Key: SQL.Query.Bindable,
        QueryValue.Wrapped._Value: SQL.Query.Representable & SQL.Query.Bindable
    {
        SQLite.JSONB.Each.select(from: "jsonb_each(\(argumentFragment))")
    }

    @available(*, deprecated, message: "rewrite: $0.jsonb(each: .root)")
    public func jsonbEach()
        -> SQL.SelectOf<SQLite.JSONB.Each<QueryValue.Wrapped._Key, QueryValue.Wrapped._Value>>
    where
        QueryValue.Wrapped._Key: SQL.QueryBindable,
        QueryValue.Wrapped._Value: SQL.QueryRepresentable & SQL.QueryBindable
    {
        self.jsonb(each: .root)
    }
}

extension SQL.Query.Expression where QueryValue: _AnyJSONRepresentable {
    public func jsonb<Context, Member: _JSONArrayRepresentation, Element: SQL.Table & Codable>(
        each path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSONB.Each<Int, SQLite.JSONB.Representation<Element>>>
    where Member._ElementRepresentation: _JSONObjectRepresentation<Element> {
        SQLite.JSONB.Each.select(from: jsonbEachFragment(path))
    }

    @available(*, deprecated, renamed: "jsonb(each:)")
    public func jsonbEach<Context, Member: _JSONArrayRepresentation, Element: SQL.Table & Codable>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSONB.Each<Int, SQLite.JSONB.Representation<Element>>>
    where Member._ElementRepresentation: _JSONObjectRepresentation<Element> {
        self.jsonb(each: path)
    }

    public func jsonb<Context, Member: _JSONArrayRepresentation>(
        each path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSONB.Each<Int, Member._Element>>
    where Member._Element: SQL.Query.Representable & SQL.Query.Bindable {
        SQLite.JSONB.Each.select(from: jsonbEachFragment(path))
    }

    @available(*, deprecated, renamed: "jsonb(each:)")
    public func jsonbEach<Context, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSONB.Each<Int, Member._Element>>
    where Member._Element: SQL.QueryRepresentable & SQL.QueryBindable {
        self.jsonb(each: path)
    }

    public func jsonb<Context, Member: _JSONDictionaryRepresentation, Element: SQL.Table & Codable>(
        each path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSONB.Each<Member._Key, SQLite.JSONB.Representation<Element>>>
    where
        Member._Key: SQL.Query.Bindable,
        Member._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        SQLite.JSONB.Each.select(from: jsonbEachFragment(path))
    }

    @available(*, deprecated, renamed: "jsonb(each:)")
    public func jsonbEach<Context, Member: _JSONDictionaryRepresentation, Element: SQL.Table & Codable>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSONB.Each<Member._Key, SQLite.JSONB.Representation<Element>>>
    where
        Member._Key: SQL.QueryBindable,
        Member._ValueRepresentation: _JSONObjectRepresentation<Element>
    {
        self.jsonb(each: path)
    }

    public func jsonb<Context, Member: _JSONDictionaryRepresentation>(
        each path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSONB.Each<Member._Key, Member._Value>>
    where Member._Key: SQL.Query.Bindable, Member._Value: SQL.Query.Representable & SQL.Query.Bindable {
        SQLite.JSONB.Each.select(from: jsonbEachFragment(path))
    }

    @available(*, deprecated, renamed: "jsonb(each:)")
    public func jsonbEach<Context, Member: _JSONDictionaryRepresentation>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> SQL.SelectOf<SQLite.JSONB.Each<Member._Key, Member._Value>>
    where Member._Key: SQL.QueryBindable, Member._Value: SQL.QueryRepresentable & SQL.QueryBindable {
        self.jsonb(each: path)
    }
}

extension SQLite.JSON {
    public struct Each<
        Key: SQL.Query.Representable & SQL.Query.Bindable,
        Value: SQL.Query.Representable & SQL.Query.Bindable
    >: SQL.Table {
        public let key: Key.QueryOutput

        public let value: Value.QueryOutput
    }
}

extension SQLite.JSON.Each {
    public static var tableName: String { "json_each" }

    public static var columns: TableColumns { TableColumns() }

    public static var _columnWidth: Int { 2 }

    static func select(from tableReference: ISO.`9075`.Fragment) -> SQL.SelectOf<Self> {
        var select = all.select()
        select.tableReference = tableReference
        return select
    }
}

extension SQLite.JSON.Each: SQL.Query.Representable {
    public typealias QueryOutput = SQLite.JSON.Each
}

extension SQLite.JSON.Each: SQL.Query.Decodable {
    public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
        self.key = try Key(decoder: &decoder).queryOutput
        self.value = try Value(decoder: &decoder).queryOutput
    }
}

extension SQLite.JSON.Each: Sendable where Key.QueryOutput: Sendable, Value.QueryOutput: Sendable {}

extension SQLite.JSON.Each: Equatable where Key.QueryOutput: Equatable, Value.QueryOutput: Equatable {}

extension SQL.Query.Expression {
    fileprivate func jsonEachFragment<Root, Context, Member>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, Root>, SQLite.JSON.Path<Context, Member>>
    ) -> ISO.`9075`.Fragment {
        eachFragment("json_each", path)
    }

    fileprivate func jsonbEachFragment<Root, Context, Member>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, Root>, SQLite.JSON.Path<Context, Member>>
    ) -> ISO.`9075`.Fragment {
        eachFragment("jsonb_each", path)
    }

    private func eachFragment<Root, Context, Member>(
        _ function: ISO.`9075`.Fragment,
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, Root>, SQLite.JSON.Path<Context, Member>>
    ) -> ISO.`9075`.Fragment {
        """
        \(function)(\
        \(argumentFragment), \
        \(text: SQLite.JSON.Path()[keyPath: path].pathString)\
        )
        """
    }
}

extension SQLite {
    @available(*, deprecated, renamed: "JSON.Each")
    public typealias JSONEach<
        Key: SQL.QueryRepresentable & SQL.QueryBindable,
        Value: SQL.QueryRepresentable & SQL.QueryBindable
    > = JSON.Each<Key, Value>
}
