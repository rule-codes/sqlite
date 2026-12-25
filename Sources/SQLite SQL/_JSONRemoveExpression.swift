#if SQL
    public import ISO_9075_2
    public import SQL

    @frozen public struct _JSONRemoveExpression<QueryValue: SQL.Query.Representable>: _JSONMutationExpression {
        let function: ISO.`9075`.`2`.Fragment
        let base: ISO.`9075`.`2`.Fragment
        let arguments: [ISO.`9075`.`2`.Fragment]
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

        public func json<Context: _JSONPathElementContext, Member>(
            remove path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
        ) -> _JSONRemoveExpression<QueryValue> {
            appending(.jsonArguments(path))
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

        public func jsonb<Context: _JSONPathElementContext, Member>(
            remove path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
        ) -> _JSONRemoveExpression<QueryValue> {
            appending(.jsonArguments(path))
        }
    }
#endif
