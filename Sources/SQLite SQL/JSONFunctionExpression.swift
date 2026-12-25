#if SQL
    public import ISO_9075_2
    public import SQL

    extension SQL.Query.Expression where QueryValue: _AnyJSONRepresentable {
        public func json<Context, Member: SQL.Query.Representable>(
            extract path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >
        ) -> some SQL.Query.Expression<Member> {
            _jsonExtract(path)
        }

        @_documentation(visibility: private)
        public func json<
            Context: _OptionalJSONPathContext,
            Member: SQL.Query.Representable
        >(
            extract path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >
        ) -> some SQL.Query.Expression<Member._Optionalized> {
            _jsonExtract(path)
        }

        public func json(
            group duplicates: SQLite.Duplicates,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<SQLite.JSON.Representation<[QueryValue.QueryOutput]>> {
            _jsonGroupArray(quantifier: duplicates.quantifier, order: Bool?.none, filter: filter)
        }

        public func json(
            group duplicates: SQLite.Duplicates,
            order: some SQL.Query.Expression,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<SQLite.JSON.Representation<[QueryValue.QueryOutput]>> {
            _jsonGroupArray(quantifier: duplicates.quantifier, order: order, filter: filter)
        }
    }

    extension SQL.Query.Expression where QueryValue: _AnyJSONRepresentable {
        public func jsonb<Context, Member: SQL.Query.Representable>(
            extract path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >
        ) -> some SQL.Query.Expression<Member> {
            _jsonbExtract(path)
        }

        @_documentation(visibility: private)
        public func jsonb<
            Context: _OptionalJSONPathContext,
            Member: SQL.Query.Representable
        >(
            extract path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >
        ) -> some SQL.Query.Expression<Member._Optionalized> {
            _jsonbExtract(path)
        }

        public func jsonb(
            group duplicates: SQLite.Duplicates,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<SQLite.JSONB.Representation<[QueryValue.QueryOutput]>> {
            _jsonbGroupArray(quantifier: duplicates.quantifier, order: Bool?.none, filter: filter)
        }

        public func jsonb(
            group duplicates: SQLite.Duplicates,
            order: some SQL.Query.Expression,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<SQLite.JSONB.Representation<[QueryValue.QueryOutput]>> {
            _jsonbGroupArray(quantifier: duplicates.quantifier, order: order, filter: filter)
        }
    }

    extension SQL.Query.Expression where QueryValue: _AnyJSONRepresentable {
        public func json<Context: _RequiredJSONPathContext, Member: SQL.Query.Bindable>(
            set path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member>
        ) -> _JSONSetExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
            _JSONSetExpression(
                function: "json_set",
                base: argumentFragment,
                arguments: [.jsonSetArguments("json_object", path, .jsonEncoded(value))]
            )
        }

        public func json<Member: SQL.Query.Bindable & SQL::_OptionalProtocol>(
            insert path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<_JSONPathMember, Member>
            >,
            _ value: some SQL.Query.Expression<Member.Wrapped>
        ) -> _JSONInsertExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>>
        where Member.Wrapped: SQL.Query.Bindable {
            _JSONInsertExpression(
                function: "json_insert",
                base: argumentFragment,
                arguments: [.jsonArguments(path, .jsonEncoded(value))]
            )
        }

        public func json<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
            append path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member._Element>
        ) -> _JSONInsertExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>>
        where Member._Element: SQL.Query.Bindable {
            _JSONInsertExpression(
                function: "json_insert",
                base: argumentFragment,
                arguments: [.jsonArguments(path, appending: "[#]", .jsonEncoded(value))]
            )
        }

        @_documentation(visibility: private)
        public func json<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
            append path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member._ElementRepresentation>
        ) -> _JSONInsertExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
            _JSONInsertExpression(
                function: "json_insert",
                base: argumentFragment,
                arguments: [.jsonArguments(path, appending: "[#]", .jsonEncoded(value))]
            )
        }

        @_documentation(visibility: private)
        public func json<
            Context: _RequiredJSONPathContext,
            Member: SQL::_OptionalProtocol
        >(
            append path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member.Wrapped._Element>
        ) -> _JSONInsertExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>>
        where Member.Wrapped: _JSONArrayRepresentation, Member.Wrapped._Element: SQL.Query.Bindable {
            _JSONInsertExpression(
                function: "json_insert",
                base: argumentFragment,
                arguments: [.jsonArguments(path, appending: "[#]", .jsonEncoded(value))]
            )
        }

        @_documentation(visibility: private)
        public func json<
            Context: _RequiredJSONPathContext,
            Member: SQL::_OptionalProtocol
        >(
            append path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member.Wrapped._ElementRepresentation>
        ) -> _JSONInsertExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>>
        where Member.Wrapped: _JSONArrayRepresentation {
            _JSONInsertExpression(
                function: "json_insert",
                base: argumentFragment,
                arguments: [.jsonArguments(path, appending: "[#]", .jsonEncoded(value))]
            )
        }

        public func json<
            Context: _JSONPathMemberContext,
            Member: SQL::_OptionalProtocol
        >(
            remove path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >
        ) -> _JSONRemoveExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
            _JSONRemoveExpression(
                function: "json_remove",
                base: argumentFragment,
                arguments: [.jsonArguments(path)]
            )
        }

        public func json<Context: _JSONPathElementContext, Member>(
            remove path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >
        ) -> _JSONRemoveExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
            _JSONRemoveExpression(
                function: "json_remove",
                base: argumentFragment,
                arguments: [.jsonArguments(path)]
            )
        }

        public func json<Context: _JSONPathMemberContext, Member: SQL.Query.Bindable>(
            replace path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member.Wrapped>
        ) -> _JSONReplaceExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>>
        where Member: SQL::_OptionalProtocol, Member.Wrapped: SQL.Query.Bindable {
            _JSONReplaceExpression(
                function: "json_replace",
                base: argumentFragment,
                arguments: [.jsonArguments(path, .jsonEncoded(value))]
            )
        }

        public func json<Context: _JSONPathElementContext, Member: SQL.Query.Bindable>(
            replace path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member>
        ) -> _JSONReplaceExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
            _JSONReplaceExpression(
                function: "json_replace",
                base: argumentFragment,
                arguments: [.jsonArguments(path, .jsonEncoded(value))]
            )
        }

        @_disfavoredOverload
        @_documentation(visibility: private)
        public func json<
            Context: _JSONPathMemberContext & _OptionalJSONPathContext,
            Member: SQL.Query.Bindable
        >(
            replace path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member>
        ) -> _JSONReplaceExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
            _JSONReplaceExpression(
                function: "json_replace",
                base: argumentFragment,
                arguments: [.jsonArguments(path, .jsonEncoded(value))]
            )
        }
    }

    extension SQL.Query.Expression
    where QueryValue: _AnyJSONRepresentable & _JSONArrayRepresentation {
        public func json(
            count _: SQLite.JSON.Root
        ) -> some SQL.Query.Expression<Int> {
            SQL.Expression("json_array_length(\(argumentFragment))")
        }
    }

    extension SQL.Query.Expression where QueryValue: _AnyJSONRepresentable {
        public func json<Context, Member: _JSONArrayRepresentation>(
            count path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
        ) -> some SQL.Query.Expression<Int> {
            _jsonArrayLength(path)
        }

        @_documentation(visibility: private)
        public func json<
            Context: _OptionalJSONPathContext,
            Member: _JSONArrayRepresentation
        >(
            count path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
        ) -> some SQL.Query.Expression<Int?> {
            _jsonArrayLength(path)
        }

        @_documentation(visibility: private)
        public func json<Context, Member: SQL::_OptionalProtocol>(
            count path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
        ) -> some SQL.Query.Expression<Int?>
        where Member.Wrapped: _JSONArrayRepresentation {
            _jsonArrayLength(path)
        }
    }

    extension SQL.Query.Expression
    where
        QueryValue: _AnyJSONRepresentable,
        QueryValue.QueryOutput: RangeReplaceableCollection,
        QueryValue.QueryOutput.Element: Codable
    {
        public func json(
            append value: some SQL.Query.Expression<QueryValue.QueryOutput.Element>
        ) -> _JSONInsertExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>>
        where QueryValue.QueryOutput.Element: SQL.Query.Bindable {
            self.json(append: \.self, value)
        }

        @_documentation(visibility: private)
        public func json(
            append value: some SQL.Query.Expression<SQLite.JSON.Representation<QueryValue.QueryOutput.Element>>
        ) -> _JSONInsertExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
            self.json(append: \.self, value)
        }
    }

    extension SQL.Query.Expression where QueryValue: _AnyJSONRepresentable {
        public func json<Context: _JSONPathElementContext, Member: SQL.Query.Bindable>(
            splice path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member>
        ) -> _JSONArrayInsertExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
            _JSONArrayInsertExpression(
                function: "json_array_insert",
                base: argumentFragment,
                arguments: [.jsonArguments(path, .jsonEncoded(value))]
            )
        }
    }

    extension SQL.Query.Expression where QueryValue: _AnyJSONRepresentable {
        public func jsonb<Context: _RequiredJSONPathContext, Member: SQL.Query.Bindable>(
            set path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member>
        ) -> _JSONSetExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
            _JSONSetExpression(
                function: "jsonb_set",
                base: argumentFragment,
                arguments: [.jsonSetArguments("jsonb_object", path, .jsonEncoded(value))]
            )
        }

        public func jsonb<Member: SQL.Query.Bindable & SQL::_OptionalProtocol>(
            insert path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<_JSONPathMember, Member>
            >,
            _ value: some SQL.Query.Expression<Member.Wrapped>
        ) -> _JSONInsertExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>>
        where Member.Wrapped: SQL.Query.Bindable {
            _JSONInsertExpression(
                function: "jsonb_insert",
                base: argumentFragment,
                arguments: [.jsonArguments(path, .jsonEncoded(value))]
            )
        }

        public func jsonb<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
            append path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member._Element>
        ) -> _JSONInsertExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>>
        where Member._Element: SQL.Query.Bindable {
            _JSONInsertExpression(
                function: "jsonb_insert",
                base: argumentFragment,
                arguments: [.jsonArguments(path, appending: "[#]", .jsonEncoded(value))]
            )
        }

        @_documentation(visibility: private)
        public func jsonb<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
            append path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member._ElementRepresentation>
        ) -> _JSONInsertExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
            _JSONInsertExpression(
                function: "jsonb_insert",
                base: argumentFragment,
                arguments: [.jsonArguments(path, appending: "[#]", .jsonEncoded(value))]
            )
        }

        @_documentation(visibility: private)
        public func jsonb<
            Context: _RequiredJSONPathContext,
            Member: SQL::_OptionalProtocol
        >(
            append path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member.Wrapped._Element>
        ) -> _JSONInsertExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>>
        where Member.Wrapped: _JSONArrayRepresentation, Member.Wrapped._Element: SQL.Query.Bindable {
            _JSONInsertExpression(
                function: "jsonb_insert",
                base: argumentFragment,
                arguments: [.jsonArguments(path, appending: "[#]", .jsonEncoded(value))]
            )
        }

        @_documentation(visibility: private)
        public func jsonb<
            Context: _RequiredJSONPathContext,
            Member: SQL::_OptionalProtocol
        >(
            append path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member.Wrapped._ElementRepresentation>
        ) -> _JSONInsertExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>>
        where Member.Wrapped: _JSONArrayRepresentation {
            _JSONInsertExpression(
                function: "jsonb_insert",
                base: argumentFragment,
                arguments: [.jsonArguments(path, appending: "[#]", .jsonEncoded(value))]
            )
        }

        public func jsonb<
            Context: _JSONPathMemberContext,
            Member: SQL::_OptionalProtocol
        >(
            remove path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >
        ) -> _JSONRemoveExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
            _JSONRemoveExpression(
                function: "jsonb_remove",
                base: argumentFragment,
                arguments: [.jsonArguments(path)]
            )
        }

        public func jsonb<Context: _JSONPathElementContext, Member>(
            remove path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >
        ) -> _JSONRemoveExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
            _JSONRemoveExpression(
                function: "jsonb_remove",
                base: argumentFragment,
                arguments: [.jsonArguments(path)]
            )
        }

        public func jsonb<Context: _JSONPathMemberContext, Member: SQL.Query.Bindable>(
            replace path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member.Wrapped>
        ) -> _JSONReplaceExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>>
        where Member: SQL::_OptionalProtocol, Member.Wrapped: SQL.Query.Bindable {
            _JSONReplaceExpression(
                function: "jsonb_replace",
                base: argumentFragment,
                arguments: [.jsonArguments(path, .jsonEncoded(value))]
            )
        }

        public func jsonb<Context: _JSONPathElementContext, Member: SQL.Query.Bindable>(
            replace path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member>
        ) -> _JSONReplaceExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
            _JSONReplaceExpression(
                function: "jsonb_replace",
                base: argumentFragment,
                arguments: [.jsonArguments(path, .jsonEncoded(value))]
            )
        }

        @_disfavoredOverload
        @_documentation(visibility: private)
        public func jsonb<
            Context: _JSONPathMemberContext & _OptionalJSONPathContext,
            Member: SQL.Query.Bindable
        >(
            replace path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member>
        ) -> _JSONReplaceExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
            _JSONReplaceExpression(
                function: "jsonb_replace",
                base: argumentFragment,
                arguments: [.jsonArguments(path, .jsonEncoded(value))]
            )
        }
    }

    extension SQL.Query.Expression
    where
        QueryValue: _AnyJSONRepresentable,
        QueryValue.QueryOutput: RangeReplaceableCollection,
        QueryValue.QueryOutput.Element: Codable
    {
        public func jsonb(
            append value: some SQL.Query.Expression<QueryValue.QueryOutput.Element>
        ) -> _JSONInsertExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>>
        where QueryValue.QueryOutput.Element: SQL.Query.Bindable {
            self.jsonb(append: \.self, value)
        }

        @_documentation(visibility: private)
        public func jsonb(
            append value: some SQL.Query.Expression<SQLite.JSONB.Representation<QueryValue.QueryOutput.Element>>
        ) -> _JSONInsertExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
            self.jsonb(append: \.self, value)
        }
    }

    extension SQL.Query.Expression where QueryValue: _AnyJSONRepresentable {
        public func jsonb<Context: _JSONPathElementContext, Member: SQL.Query.Bindable>(
            splice path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
                SQLite.JSON.Path<Context, Member>
            >,
            _ value: some SQL.Query.Expression<Member>
        ) -> _JSONArrayInsertExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
            _JSONArrayInsertExpression(
                function: "jsonb_array_insert",
                base: argumentFragment,
                arguments: [.jsonArguments(path, .jsonEncoded(value))]
            )
        }
    }

    extension SQL.Query.Expression
    where QueryValue: SQL::_OptionalProtocol, QueryValue.Wrapped: _AnyJSONRepresentable {
        public func json<Context, Member: SQL.Query.Representable>(
            extract path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue.Wrapped>, SQLite.JSON.Path<Context, Member>>
        ) -> some SQL.Query.Expression<Member._Optionalized> {
            _jsonExtract(path)
        }

        public func json(
            group duplicates: SQLite.Duplicates,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<SQLite.JSON.Representation<[QueryValue.Wrapped.QueryOutput?]>> {
            _jsonGroupArray(quantifier: duplicates.quantifier, order: Bool?.none, filter: filter)
        }

        public func json(
            group duplicates: SQLite.Duplicates,
            order: some SQL.Query.Expression,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<SQLite.JSON.Representation<[QueryValue.Wrapped.QueryOutput?]>> {
            _jsonGroupArray(quantifier: duplicates.quantifier, order: order, filter: filter)
        }
    }

    extension SQL.Query.Expression
    where QueryValue: SQL::_OptionalProtocol, QueryValue.Wrapped: _AnyJSONRepresentable {
        public func jsonb<Context, Member: SQL.Query.Representable>(
            extract path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue.Wrapped>, SQLite.JSON.Path<Context, Member>>
        ) -> some SQL.Query.Expression<Member._Optionalized> {
            _jsonbExtract(path)
        }

        public func jsonb(
            group duplicates: SQLite.Duplicates,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<SQLite.JSONB.Representation<[QueryValue.Wrapped.QueryOutput?]>> {
            _jsonbGroupArray(quantifier: duplicates.quantifier, order: Bool?.none, filter: filter)
        }

        public func jsonb(
            group duplicates: SQLite.Duplicates,
            order: some SQL.Query.Expression,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<SQLite.JSONB.Representation<[QueryValue.Wrapped.QueryOutput?]>> {
            _jsonbGroupArray(quantifier: duplicates.quantifier, order: order, filter: filter)
        }
    }

    extension SQL.Query.Expression {
        private func _jsonExtract<Root, Context, Member: SQL.Query.Representable, Result>(
            _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, Root>, SQLite.JSON.Path<Context, Member>>
        ) -> SQL.Expression<Result> {
            SQL.Expression(_jsonExtract("json_extract", path))
        }

        private func _jsonbExtract<Root, Context, Member: SQL.Query.Representable, Result>(
            _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, Root>, SQLite.JSON.Path<Context, Member>>
        ) -> JSONFunctionExpression<Result> {
            JSONFunctionExpression(
                base: _jsonExtract("jsonb_extract", path),
                selected: Member.fragment(decoding: _jsonExtract("json_extract", path))
            )
        }

        private func _jsonArrayLength<Root, Context, Member, Result>(
            _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, Root>, SQLite.JSON.Path<Context, Member>>
        ) -> SQL.Expression<Result> {
            SQL.Expression(
                """
                json_array_length(\
                \(argumentFragment), \
                \(text: SQLite.JSON.Path()[keyPath: path].pathString)\
                )
                """
            )
        }

        private func _jsonExtract<Root, Context, Member: SQL.Query.Representable>(
            _ function: ISO.`9075`.`2`.Fragment,
            _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, Root>, SQLite.JSON.Path<Context, Member>>
        ) -> ISO.`9075`.`2`.Fragment {
            Member._queryFragment(
                jsonDecoding: """
                    \(function)(\
                    \(argumentFragment), \
                    \(text: SQLite.JSON.Path()[keyPath: path].pathString)\
                    )
                    """
            )
        }

        private func _jsonGroupArray<Result>(
            quantifier: SQL.Quantifier,
            order: (some SQL.Query.Expression)?,
            filter: (some SQL.Query.Expression<Bool>)?
        ) -> SQL.Query.Aggregate<Result> {
            SQL.Query.Aggregate(
                "json_group_array",
                quantifier: quantifier,
                ["json(\(argumentFragment))"],
                order: order?.fragment,
                filter: filter?.fragment
            )
        }

        private func _jsonbGroupArray<Result>(
            quantifier: SQL.Quantifier,
            order: (some SQL.Query.Expression)?,
            filter: (some SQL.Query.Expression<Bool>)?
        ) -> SQL.Query.Aggregate<Result> {
            SQL.Query.Aggregate(
                "jsonb_group_array",
                quantifier: quantifier,
                ["jsonb(\(argumentFragment))"],
                order: order?.fragment,
                filter: filter?.fragment
            )
        }
    }

    private struct JSONFunctionExpression<QueryValue>: SQL.Query.Expression {
        let base: ISO.`9075`.`2`.Fragment
        let selected: ISO.`9075`.`2`.Fragment
    }

    extension JSONFunctionExpression {
        var fragment: ISO.`9075`.`2`.Fragment {
            _isSelecting ? selected : base
        }
    }
#endif
