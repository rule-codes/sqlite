public import ISO_9075_Foundation
public import SQL

public struct _JSONReplaceExpression<QueryValue: SQL.Query.Representable>: _JSONMutationExpression {
    let function: ISO.`9075`.Fragment
    let base: ISO.`9075`.Fragment
    let arguments: [ISO.`9075`.Fragment]
}

extension _JSONReplaceExpression where QueryValue: _JSONRepresentable {
    public func json<Context: _JSONPathMemberContext, Member: SQL.Query.Bindable>(
        replace path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.Query.Expression<Member.Wrapped>
    ) -> _JSONReplaceExpression<QueryValue>
    where Member: SQL::_OptionalProtocol, Member.Wrapped: SQL.Query.Bindable {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "json(replace:_:)")
    public func jsonReplace<Context: _JSONPathMemberContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member.Wrapped>
    ) -> _JSONReplaceExpression<QueryValue>
    where Member: SQL::_OptionalProtocol, Member.Wrapped: SQL.QueryBindable {
        self.json(replace: path, value)
    }

    public func json<Context: _JSONPathElementContext, Member: SQL.Query.Bindable>(
        replace path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.Query.Expression<Member>
    ) -> _JSONReplaceExpression<QueryValue> {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "json(replace:_:)")
    public func jsonReplace<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONReplaceExpression<QueryValue> {
        self.json(replace: path, value)
    }

    @_disfavoredOverload
    public func json<
        Context: _JSONPathMemberContext & _OptionalJSONPathContext,
        Member: SQL.Query.Bindable
    >(
        replace path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.Query.Expression<Member>
    ) -> _JSONReplaceExpression<QueryValue> {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    @_disfavoredOverload
    @available(*, deprecated, renamed: "json(replace:_:)")
    public func jsonReplace<
        Context: _JSONPathMemberContext & _OptionalJSONPathContext,
        Member: SQL.QueryBindable
    >(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONReplaceExpression<QueryValue> {
        self.json(replace: path, value)
    }
}

extension _JSONReplaceExpression where QueryValue: _JSONBRepresentable {
    public func jsonb<Context: _JSONPathMemberContext, Member: SQL.Query.Bindable>(
        replace path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.Query.Expression<Member.Wrapped>
    ) -> _JSONReplaceExpression<QueryValue>
    where Member: SQL::_OptionalProtocol, Member.Wrapped: SQL.Query.Bindable {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "jsonb(replace:_:)")
    public func jsonbReplace<Context: _JSONPathMemberContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member.Wrapped>
    ) -> _JSONReplaceExpression<QueryValue>
    where Member: SQL::_OptionalProtocol, Member.Wrapped: SQL.QueryBindable {
        self.jsonb(replace: path, value)
    }

    public func jsonb<Context: _JSONPathElementContext, Member: SQL.Query.Bindable>(
        replace path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.Query.Expression<Member>
    ) -> _JSONReplaceExpression<QueryValue> {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "jsonb(replace:_:)")
    public func jsonbReplace<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONReplaceExpression<QueryValue> {
        self.jsonb(replace: path, value)
    }

    @_disfavoredOverload
    public func jsonb<
        Context: _JSONPathMemberContext & _OptionalJSONPathContext,
        Member: SQL.Query.Bindable
    >(
        replace path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.Query.Expression<Member>
    ) -> _JSONReplaceExpression<QueryValue> {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    @_disfavoredOverload
    @available(*, deprecated, renamed: "jsonb(replace:_:)")
    public func jsonbReplace<
        Context: _JSONPathMemberContext & _OptionalJSONPathContext,
        Member: SQL.QueryBindable
    >(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONReplaceExpression<QueryValue> {
        self.jsonb(replace: path, value)
    }
}
