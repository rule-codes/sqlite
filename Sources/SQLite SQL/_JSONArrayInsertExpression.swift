#if SQL
    public import ISO_9075_2
    public import SQL

    @frozen public struct _JSONArrayInsertExpression<QueryValue: SQL.Query.Representable>: _JSONMutationExpression {
        let function: ISO.`9075`.`2`.Fragment
        let base: ISO.`9075`.`2`.Fragment
        let arguments: [ISO.`9075`.`2`.Fragment]
    }

    extension _JSONArrayInsertExpression where QueryValue: _JSONRepresentable {
        public func json<Context: _JSONPathElementContext, Member: SQL.Query.Bindable>(
            splice path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
            _ value: some SQL.Query.Expression<Member>
        ) -> _JSONArrayInsertExpression<QueryValue> {
            appending(.jsonArguments(path, .jsonEncoded(value)))
        }
    }

    extension _JSONArrayInsertExpression where QueryValue: _JSONBRepresentable {
        public func jsonb<Context: _JSONPathElementContext, Member: SQL.Query.Bindable>(
            splice path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
            _ value: some SQL.Query.Expression<Member>
        ) -> _JSONArrayInsertExpression<QueryValue> {
            appending(.jsonArguments(path, .jsonEncoded(value)))
        }
    }
#endif
