#if SQL
    public import ISO_9075_2
    public import SQL

    @frozen public struct _JSONReplaceExpression<QueryValue: SQL.Query.Representable>: _JSONMutationExpression {
        let function: ISO.`9075`.`2`.Fragment
        let base: ISO.`9075`.`2`.Fragment
        let arguments: [ISO.`9075`.`2`.Fragment]
    }

    extension _JSONReplaceExpression where QueryValue: _JSONRepresentable {
        public func json<Context: _JSONPathMemberContext, Member: SQL.Query.Bindable>(
            replace path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
            _ value: some SQL.Query.Expression<Member.Wrapped>
        ) -> _JSONReplaceExpression<QueryValue>
        where Member: SQL::_OptionalProtocol, Member.Wrapped: SQL.Query.Bindable {
            appending(.jsonArguments(path, .jsonEncoded(value)))
        }

        public func json<Context: _JSONPathElementContext, Member: SQL.Query.Bindable>(
            replace path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
            _ value: some SQL.Query.Expression<Member>
        ) -> _JSONReplaceExpression<QueryValue> {
            appending(.jsonArguments(path, .jsonEncoded(value)))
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
    }

    extension _JSONReplaceExpression where QueryValue: _JSONBRepresentable {
        public func jsonb<Context: _JSONPathMemberContext, Member: SQL.Query.Bindable>(
            replace path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
            _ value: some SQL.Query.Expression<Member.Wrapped>
        ) -> _JSONReplaceExpression<QueryValue>
        where Member: SQL::_OptionalProtocol, Member.Wrapped: SQL.Query.Bindable {
            appending(.jsonArguments(path, .jsonEncoded(value)))
        }

        public func jsonb<Context: _JSONPathElementContext, Member: SQL.Query.Bindable>(
            replace path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
            _ value: some SQL.Query.Expression<Member>
        ) -> _JSONReplaceExpression<QueryValue> {
            appending(.jsonArguments(path, .jsonEncoded(value)))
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
    }
#endif
