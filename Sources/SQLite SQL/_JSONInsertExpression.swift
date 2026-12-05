public import ISO_9075_Foundation
public import SQL

public struct _JSONInsertExpression<QueryValue: SQL.Query.Representable>: _JSONMutationExpression {
    let function: ISO.`9075`.Fragment
    let base: ISO.`9075`.Fragment
    let arguments: [ISO.`9075`.Fragment]
}

extension _JSONInsertExpression where QueryValue: _JSONRepresentable {
    public func json<Member: SQL.Query.Bindable & SQL::_OptionalProtocol>(
        insert path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<_JSONPathMember, Member>>,
        _ value: some SQL.Query.Expression<Member.Wrapped>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: SQL.Query.Bindable {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "json(insert:_:)")
    public func jsonInsert<Member: SQL.QueryBindable & SQL::_OptionalProtocol>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<_JSONPathMember, Member>>,
        _ value: some SQL.QueryExpression<Member.Wrapped>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: SQL.QueryBindable {
        self.json(insert: path, value)
    }

    public func json<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        append path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.Query.Expression<Member._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where Member._Element: SQL.Query.Bindable {
        appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "json(append:_:)")
    public func jsonAppend<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where Member._Element: SQL.QueryBindable {
        self.json(append: path, value)
    }

    public func json<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        append path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.Query.Expression<Member._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue> {
        appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "json(append:_:)")
    public func jsonAppend<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue> {
        self.json(append: path, value)
    }

    public func json<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        append path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.Query.Expression<Member.Wrapped._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: _JSONArrayRepresentation, Member.Wrapped._Element: SQL.Query.Bindable {
        appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "json(append:_:)")
    public func jsonAppend<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member.Wrapped._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: _JSONArrayRepresentation, Member.Wrapped._Element: SQL.QueryBindable {
        self.json(append: path, value)
    }

    public func json<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        append path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.Query.Expression<Member.Wrapped._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: _JSONArrayRepresentation {
        appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "json(append:_:)")
    public func jsonAppend<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member.Wrapped._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: _JSONArrayRepresentation {
        self.json(append: path, value)
    }
}

extension _JSONInsertExpression
where QueryValue: _JSONRepresentable & _JSONArrayRepresentation {
    public func json(
        append value: some SQL.Query.Expression<QueryValue._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where QueryValue._Element: SQL.Query.Bindable {
        self.json(append: \.self, value)
    }

    @available(*, deprecated, renamed: "json(append:)")
    public func jsonAppend(
        _ value: some SQL.QueryExpression<QueryValue._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where QueryValue._Element: SQL.QueryBindable {
        self.json(append: value)
    }

    public func json(
        append value: some SQL.Query.Expression<QueryValue._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue> {
        self.json(append: \.self, value)
    }

    @available(*, deprecated, renamed: "json(append:)")
    public func jsonAppend(
        _ value: some SQL.QueryExpression<QueryValue._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue> {
        self.json(append: value)
    }
}

extension _JSONInsertExpression where QueryValue: _JSONBRepresentable {
    public func jsonb<Member: SQL.Query.Bindable & SQL::_OptionalProtocol>(
        insert path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<_JSONPathMember, Member>>,
        _ value: some SQL.Query.Expression<Member.Wrapped>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: SQL.Query.Bindable {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "jsonb(insert:_:)")
    public func jsonbInsert<Member: SQL.QueryBindable & SQL::_OptionalProtocol>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<_JSONPathMember, Member>>,
        _ value: some SQL.QueryExpression<Member.Wrapped>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: SQL.QueryBindable {
        self.jsonb(insert: path, value)
    }

    public func jsonb<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        append path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.Query.Expression<Member._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where Member._Element: SQL.Query.Bindable {
        appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "jsonb(append:_:)")
    public func jsonbAppend<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where Member._Element: SQL.QueryBindable {
        self.jsonb(append: path, value)
    }

    public func jsonb<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        append path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.Query.Expression<Member._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue> {
        appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "jsonb(append:_:)")
    public func jsonbAppend<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue> {
        self.jsonb(append: path, value)
    }

    public func jsonb<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        append path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.Query.Expression<Member.Wrapped._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: _JSONArrayRepresentation, Member.Wrapped._Element: SQL.Query.Bindable {
        appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "jsonb(append:_:)")
    public func jsonbAppend<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member.Wrapped._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: _JSONArrayRepresentation, Member.Wrapped._Element: SQL.QueryBindable {
        self.jsonb(append: path, value)
    }

    public func jsonb<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        append path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.Query.Expression<Member.Wrapped._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: _JSONArrayRepresentation {
        appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "jsonb(append:_:)")
    public func jsonbAppend<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member.Wrapped._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: _JSONArrayRepresentation {
        self.jsonb(append: path, value)
    }
}

extension _JSONInsertExpression
where QueryValue: _JSONBRepresentable & _JSONArrayRepresentation {
    public func jsonb(
        append value: some SQL.Query.Expression<QueryValue._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where QueryValue._Element: SQL.Query.Bindable {
        self.jsonb(append: \.self, value)
    }

    @available(*, deprecated, renamed: "jsonb(append:)")
    public func jsonbAppend(
        _ value: some SQL.QueryExpression<QueryValue._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where QueryValue._Element: SQL.QueryBindable {
        self.jsonb(append: value)
    }

    public func jsonb(
        append value: some SQL.Query.Expression<QueryValue._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue> {
        self.jsonb(append: \.self, value)
    }

    @available(*, deprecated, renamed: "jsonb(append:)")
    public func jsonbAppend(
        _ value: some SQL.QueryExpression<QueryValue._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue> {
        self.jsonb(append: value)
    }
}
