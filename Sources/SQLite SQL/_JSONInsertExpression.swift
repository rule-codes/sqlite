#if SQL
    public import ISO_9075_2
    public import SQL

    @frozen public struct _JSONInsertExpression<QueryValue: SQL.Query.Representable>: _JSONMutationExpression {
        let function: ISO.`9075`.`2`.Fragment
        let base: ISO.`9075`.`2`.Fragment
        let arguments: [ISO.`9075`.`2`.Fragment]
    }

    extension _JSONInsertExpression where QueryValue: _JSONRepresentable {
        public func json<Member: SQL.Query.Bindable & SQL::_OptionalProtocol>(
            insert path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<_JSONPathMember, Member>>,
            _ value: some SQL.Query.Expression<Member.Wrapped>
        ) -> _JSONInsertExpression<QueryValue>
        where Member.Wrapped: SQL.Query.Bindable {
            appending(.jsonArguments(path, .jsonEncoded(value)))
        }

        public func json<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
            append path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
            _ value: some SQL.Query.Expression<Member._Element>
        ) -> _JSONInsertExpression<QueryValue>
        where Member._Element: SQL.Query.Bindable {
            appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
        }

        public func json<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
            append path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
            _ value: some SQL.Query.Expression<Member._ElementRepresentation>
        ) -> _JSONInsertExpression<QueryValue> {
            appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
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
    }

    extension _JSONInsertExpression
    where QueryValue: _JSONRepresentable & _JSONArrayRepresentation {
        public func json(
            append value: some SQL.Query.Expression<QueryValue._Element>
        ) -> _JSONInsertExpression<QueryValue>
        where QueryValue._Element: SQL.Query.Bindable {
            self.json(append: \.self, value)
        }

        public func json(
            append value: some SQL.Query.Expression<QueryValue._ElementRepresentation>
        ) -> _JSONInsertExpression<QueryValue> {
            self.json(append: \.self, value)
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

        public func jsonb<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
            append path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
            _ value: some SQL.Query.Expression<Member._Element>
        ) -> _JSONInsertExpression<QueryValue>
        where Member._Element: SQL.Query.Bindable {
            appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
        }

        public func jsonb<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
            append path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>,
            _ value: some SQL.Query.Expression<Member._ElementRepresentation>
        ) -> _JSONInsertExpression<QueryValue> {
            appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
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
    }

    extension _JSONInsertExpression
    where QueryValue: _JSONBRepresentable & _JSONArrayRepresentation {
        public func jsonb(
            append value: some SQL.Query.Expression<QueryValue._Element>
        ) -> _JSONInsertExpression<QueryValue>
        where QueryValue._Element: SQL.Query.Bindable {
            self.jsonb(append: \.self, value)
        }

        public func jsonb(
            append value: some SQL.Query.Expression<QueryValue._ElementRepresentation>
        ) -> _JSONInsertExpression<QueryValue> {
            self.jsonb(append: \.self, value)
        }
    }
#endif
