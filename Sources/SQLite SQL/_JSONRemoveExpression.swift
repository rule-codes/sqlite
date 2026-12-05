public import ISO_9075_Foundation
public import SQL

public struct _JSONRemoveExpression<QueryValue: SQL.Query.Representable>: _JSONMutationExpression {
    let function: ISO.`9075`.Fragment
    let base: ISO.`9075`.Fragment
    let arguments: [ISO.`9075`.Fragment]
}

extension _JSONRemoveExpression where QueryValue: _JSONRepresentable {
    public func json<
        Context: _JSONPathMemberContext,
        Member: SQL::_OptionalProtocol
    >(
        remove path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> _JSONRemoveExpression<QueryValue> {
        appending(.jsonArguments(path))
    }

    @available(*, deprecated, renamed: "json(remove:)")
    public func jsonRemove<
        Context: _JSONPathMemberContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> _JSONRemoveExpression<QueryValue> {
        self.json(remove: path)
    }

    public func json<Context: _JSONPathElementContext, Member>(
        remove path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> _JSONRemoveExpression<QueryValue> {
        appending(.jsonArguments(path))
    }

    @available(*, deprecated, renamed: "json(remove:)")
    public func jsonRemove<Context: _JSONPathElementContext, Member>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> _JSONRemoveExpression<QueryValue> {
        self.json(remove: path)
    }
}

extension _JSONRemoveExpression where QueryValue: _JSONBRepresentable {
    public func jsonb<
        Context: _JSONPathMemberContext,
        Member: SQL::_OptionalProtocol
    >(
        remove path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> _JSONRemoveExpression<QueryValue> {
        appending(.jsonArguments(path))
    }

    @available(*, deprecated, renamed: "jsonb(remove:)")
    public func jsonbRemove<
        Context: _JSONPathMemberContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> _JSONRemoveExpression<QueryValue> {
        self.jsonb(remove: path)
    }

    public func jsonb<Context: _JSONPathElementContext, Member>(
        remove path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> _JSONRemoveExpression<QueryValue> {
        appending(.jsonArguments(path))
    }

    @available(*, deprecated, renamed: "jsonb(remove:)")
    public func jsonbRemove<Context: _JSONPathElementContext, Member>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> _JSONRemoveExpression<QueryValue> {
        self.jsonb(remove: path)
    }
}
