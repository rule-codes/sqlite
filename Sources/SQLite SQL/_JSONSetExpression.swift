#if SQL
    public import ISO_9075_2
    public import SQL

    @frozen public struct _JSONSetExpression<QueryValue: SQL.Query.Representable>: _JSONMutationExpression {
        let function: ISO.`9075`.`2`.Fragment
        let base: ISO.`9075`.`2`.Fragment
        let arguments: [ISO.`9075`.`2`.Fragment]
    }

    extension _JSONSetExpression where QueryValue: _JSONRepresentable {
        public func json<Context: _RequiredJSONPathContext, Member: SQL.Query.Bindable>(
            set path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
            _ value: some SQL.Query.Expression<Member>
        ) -> _JSONSetExpression<QueryValue> {
            appending(.jsonSetArguments("json_object", path, .jsonEncoded(value)))
        }
    }

    extension _JSONSetExpression where QueryValue: _JSONBRepresentable {
        public func jsonb<Context: _RequiredJSONPathContext, Member: SQL.Query.Bindable>(
            set path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
            _ value: some SQL.Query.Expression<Member>
        ) -> _JSONSetExpression<QueryValue> {
            appending(.jsonSetArguments("jsonb_object", path, .jsonEncoded(value)))
        }
    }
#endif
