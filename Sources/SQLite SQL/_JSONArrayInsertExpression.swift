public import ISO_9075_Foundation
public import SQL

public struct _JSONArrayInsertExpression<QueryValue: SQL.QueryRepresentable>: _JSONMutationExpression {
    let function: ISO.`9075`.Fragment
    let base: ISO.`9075`.Fragment
    let arguments: [ISO.`9075`.Fragment]
}

extension _JSONArrayInsertExpression where QueryValue: _JSONRepresentable {
    public func json<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        insert path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONArrayInsertExpression<QueryValue> {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "json(insert:_:)")
    public func jsonArrayInsert<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONArrayInsertExpression<QueryValue> {
        self.json(insert: path, value)
    }
}

extension _JSONArrayInsertExpression where QueryValue: _JSONBRepresentable {
    public func jsonb<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        insert path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONArrayInsertExpression<QueryValue> {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    @available(*, deprecated, renamed: "jsonb(insert:_:)")
    public func jsonbArrayInsert<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONArrayInsertExpression<QueryValue> {
        self.jsonb(insert: path, value)
    }
}
