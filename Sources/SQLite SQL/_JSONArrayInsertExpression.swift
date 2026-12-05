public import ISO_9075_Foundation
public import SQL

public struct _JSONArrayInsertExpression<QueryValue: SQL.Query.Representable>: _JSONMutationExpression {
    let function: ISO.`9075`.Fragment
    let base: ISO.`9075`.Fragment
    let arguments: [ISO.`9075`.Fragment]
}

extension _JSONArrayInsertExpression where QueryValue: _JSONRepresentable {
    public func json<Context: _JSONPathElementContext, Member: SQL.Query.Bindable>(
        splice path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.Query.Expression<Member>
    ) -> _JSONArrayInsertExpression<QueryValue> {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "json(splice:_:)")
    public func jsonArrayInsert<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONArrayInsertExpression<QueryValue> {
        self.json(splice: path, value)
    }
}

extension _JSONArrayInsertExpression where QueryValue: _JSONBRepresentable {
    public func jsonb<Context: _JSONPathElementContext, Member: SQL.Query.Bindable>(
        splice path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.Query.Expression<Member>
    ) -> _JSONArrayInsertExpression<QueryValue> {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "jsonb(splice:_:)")
    public func jsonbArrayInsert<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONArrayInsertExpression<QueryValue> {
        self.jsonb(splice: path, value)
    }
}
