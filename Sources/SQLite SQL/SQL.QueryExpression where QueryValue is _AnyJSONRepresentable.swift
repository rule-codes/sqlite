public import ISO_9075_Foundation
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

    @available(*, deprecated, renamed: "json(extract:)")
    public func jsonExtract<Context, Member: SQL.QueryRepresentable>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >
    ) -> some SQL.QueryExpression<Member> {
        self.json(extract: path)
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

    @_documentation(visibility: private)
    @available(*, deprecated, renamed: "json(extract:)")
    public func jsonExtract<
        Context: _OptionalJSONPathContext,
        Member: SQL.QueryRepresentable
    >(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >
    ) -> some SQL.QueryExpression<Member._Optionalized> {
        self.json(extract: path)
    }

    public func json(
        group duplicates: SQLite.Duplicates,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSON.Representation<[QueryValue.QueryOutput]>> {
        _jsonGroupArray(isDistinct: duplicates.isDistinct, order: Bool?.none, filter: filter)
    }

    @available(*, deprecated, message: "rewrite: json(group: $0 ? .removed : .kept, filter: $1)")
    public func jsonGroupArray(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSON.Representation<[QueryValue.QueryOutput]>> {
        self.json(group: isDistinct ? .removed : .kept, filter: filter)
    }

    public func json(
        group duplicates: SQLite.Duplicates,
        order: some SQL.Query.Expression,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSON.Representation<[QueryValue.QueryOutput]>> {
        _jsonGroupArray(isDistinct: duplicates.isDistinct, order: order, filter: filter)
    }

    @available(*, deprecated, message: "rewrite: json(group: $0 ? .removed : .kept, order: $1, filter: $2)")
    public func jsonGroupArray(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSON.Representation<[QueryValue.QueryOutput]>> {
        self.json(group: isDistinct ? .removed : .kept, order: order, filter: filter)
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

    @available(*, deprecated, renamed: "jsonb(extract:)")
    public func jsonbExtract<Context, Member: SQL.QueryRepresentable>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >
    ) -> some SQL.QueryExpression<Member> {
        self.jsonb(extract: path)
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

    @_documentation(visibility: private)
    @available(*, deprecated, renamed: "jsonb(extract:)")
    public func jsonbExtract<
        Context: _OptionalJSONPathContext,
        Member: SQL.QueryRepresentable
    >(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >
    ) -> some SQL.QueryExpression<Member._Optionalized> {
        self.jsonb(extract: path)
    }

    public func jsonb(
        group duplicates: SQLite.Duplicates,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSONB.Representation<[QueryValue.QueryOutput]>> {
        _jsonbGroupArray(isDistinct: duplicates.isDistinct, order: Bool?.none, filter: filter)
    }

    @available(*, deprecated, message: "rewrite: jsonb(group: $0 ? .removed : .kept, filter: $1)")
    public func jsonbGroupArray(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONB.Representation<[QueryValue.QueryOutput]>> {
        self.jsonb(group: isDistinct ? .removed : .kept, filter: filter)
    }

    public func jsonb(
        group duplicates: SQLite.Duplicates,
        order: some SQL.Query.Expression,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSONB.Representation<[QueryValue.QueryOutput]>> {
        _jsonbGroupArray(isDistinct: duplicates.isDistinct, order: order, filter: filter)
    }

    @available(*, deprecated, message: "rewrite: jsonb(group: $0 ? .removed : .kept, order: $1, filter: $2)")
    public func jsonbGroupArray(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONB.Representation<[QueryValue.QueryOutput]>> {
        self.jsonb(group: isDistinct ? .removed : .kept, order: order, filter: filter)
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

    @available(*, deprecated, renamed: "json(set:_:)")
    public func jsonSet<Context: _RequiredJSONPathContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONSetExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
        self.json(set: path, value)
    }

    @_documentation(visibility: private)
    public func json<Member: SQL.Query.Bindable>(
        set path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<_JSONPathCase, Member>
        >,
        _ value: some SQL.Query.Expression<Member>
    ) -> _JSONSetExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
        _JSONSetExpression(
            function: "json_set",
            base: argumentFragment,
            arguments: [.jsonSetArguments("json_object", path, .jsonEncoded(value))]
        )
    }

    @_documentation(visibility: private)
    @available(*, deprecated, renamed: "json(set:_:)")
    public func jsonSet<Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<_JSONPathCase, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONSetExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
        self.json(set: path, value)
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

    @available(*, deprecated, renamed: "json(insert:_:)")
    public func jsonInsert<Member: SQL.QueryBindable & SQL::_OptionalProtocol>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<_JSONPathMember, Member>
        >,
        _ value: some SQL.QueryExpression<Member.Wrapped>
    ) -> _JSONInsertExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>>
    where Member.Wrapped: SQL.QueryBindable {
        self.json(insert: path, value)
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

    @available(*, deprecated, renamed: "json(append:_:)")
    public func jsonAppend<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member._Element>
    ) -> _JSONInsertExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>>
    where Member._Element: SQL.QueryBindable {
        self.json(append: path, value)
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
    @available(*, deprecated, renamed: "json(append:_:)")
    public func jsonAppend<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member._ElementRepresentation>
    ) -> _JSONInsertExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
        self.json(append: path, value)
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
    @available(*, deprecated, renamed: "json(append:_:)")
    public func jsonAppend<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member.Wrapped._Element>
    ) -> _JSONInsertExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>>
    where Member.Wrapped: _JSONArrayRepresentation, Member.Wrapped._Element: SQL.QueryBindable {
        self.json(append: path, value)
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

    @_documentation(visibility: private)
    @available(*, deprecated, renamed: "json(append:_:)")
    public func jsonAppend<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member.Wrapped._ElementRepresentation>
    ) -> _JSONInsertExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>>
    where Member.Wrapped: _JSONArrayRepresentation {
        self.json(append: path, value)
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

    @available(*, deprecated, renamed: "json(remove:)")
    public func jsonRemove<
        Context: _JSONPathMemberContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >
    ) -> _JSONRemoveExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
        self.json(remove: path)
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

    @available(*, deprecated, renamed: "json(remove:)")
    public func jsonRemove<Context: _JSONPathElementContext, Member>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >
    ) -> _JSONRemoveExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
        self.json(remove: path)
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

    @available(*, deprecated, renamed: "json(replace:_:)")
    public func jsonReplace<Context: _JSONPathMemberContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member.Wrapped>
    ) -> _JSONReplaceExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>>
    where Member: SQL::_OptionalProtocol, Member.Wrapped: SQL.QueryBindable {
        self.json(replace: path, value)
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

    @available(*, deprecated, renamed: "json(replace:_:)")
    public func jsonReplace<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONReplaceExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
        self.json(replace: path, value)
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

    @_disfavoredOverload
    @_documentation(visibility: private)
    @available(*, deprecated, renamed: "json(replace:_:)")
    public func jsonReplace<
        Context: _JSONPathMemberContext & _OptionalJSONPathContext,
        Member: SQL.QueryBindable
    >(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONReplaceExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
        self.json(replace: path, value)
    }
}

extension SQL.Query.Expression
where QueryValue: _AnyJSONRepresentable & _JSONArrayRepresentation {
    public func json(
        count _: SQLite.JSON.Root
    ) -> some SQL.Query.Expression<Int> {
        SQL.Expression("json_array_length(\(argumentFragment))")
    }

    @available(*, deprecated, message: "rewrite: $0.json(count: .root)")
    public func jsonArrayLength() -> some SQL.QueryExpression<Int> {
        self.json(count: .root)
    }
}

extension SQL.Query.Expression where QueryValue: _AnyJSONRepresentable {
    public func json<Context, Member: _JSONArrayRepresentation>(
        count path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> some SQL.Query.Expression<Int> {
        _jsonArrayLength(path)
    }

    @available(*, deprecated, renamed: "json(count:)")
    public func jsonArrayLength<Context, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> some SQL.QueryExpression<Int> {
        self.json(count: path)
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
    @available(*, deprecated, renamed: "json(count:)")
    public func jsonArrayLength<
        Context: _OptionalJSONPathContext,
        Member: _JSONArrayRepresentation
    >(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> some SQL.QueryExpression<Int?> {
        self.json(count: path)
    }

    @_documentation(visibility: private)
    public func json<Context, Member: SQL::_OptionalProtocol>(
        count path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> some SQL.Query.Expression<Int?>
    where Member.Wrapped: _JSONArrayRepresentation {
        _jsonArrayLength(path)
    }

    @_documentation(visibility: private)
    @available(*, deprecated, renamed: "json(count:)")
    public func jsonArrayLength<Context, Member: SQL::_OptionalProtocol>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>
    ) -> some SQL.QueryExpression<Int?>
    where Member.Wrapped: _JSONArrayRepresentation {
        self.json(count: path)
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

    @available(*, deprecated, renamed: "json(append:)")
    public func jsonAppend(
        _ value: some SQL.QueryExpression<QueryValue.QueryOutput.Element>
    ) -> _JSONInsertExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>>
    where QueryValue.QueryOutput.Element: SQL.QueryBindable {
        self.json(append: value)
    }

    @_documentation(visibility: private)
    public func json(
        append value: some SQL.Query.Expression<SQLite.JSON.Representation<QueryValue.QueryOutput.Element>>
    ) -> _JSONInsertExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
        self.json(append: \.self, value)
    }

    @_documentation(visibility: private)
    @available(*, deprecated, renamed: "json(append:)")
    public func jsonAppend(
        _ value: some SQL.QueryExpression<SQLite.JSON.Representation<QueryValue.QueryOutput.Element>>
    ) -> _JSONInsertExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
        self.json(append: value)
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

    @available(*, deprecated, renamed: "json(splice:_:)")
    public func jsonArrayInsert<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONArrayInsertExpression<SQLite.JSON.Representation<QueryValue.QueryOutput>> {
        self.json(splice: path, value)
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

    @available(*, deprecated, renamed: "jsonb(set:_:)")
    public func jsonbSet<Context: _RequiredJSONPathContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONSetExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
        self.jsonb(set: path, value)
    }

    @_documentation(visibility: private)
    public func jsonb<Member: SQL.Query.Bindable>(
        set path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<_JSONPathCase, Member>
        >,
        _ value: some SQL.Query.Expression<Member>
    ) -> _JSONSetExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
        _JSONSetExpression(
            function: "jsonb_set",
            base: argumentFragment,
            arguments: [.jsonSetArguments("jsonb_object", path, .jsonEncoded(value))]
        )
    }

    @_documentation(visibility: private)
    @available(*, deprecated, renamed: "jsonb(set:_:)")
    public func jsonbSet<Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<_JSONPathCase, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONSetExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
        self.jsonb(set: path, value)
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

    @available(*, deprecated, renamed: "jsonb(insert:_:)")
    public func jsonbInsert<Member: SQL.QueryBindable & SQL::_OptionalProtocol>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<_JSONPathMember, Member>
        >,
        _ value: some SQL.QueryExpression<Member.Wrapped>
    ) -> _JSONInsertExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>>
    where Member.Wrapped: SQL.QueryBindable {
        self.jsonb(insert: path, value)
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

    @available(*, deprecated, renamed: "jsonb(append:_:)")
    public func jsonbAppend<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member._Element>
    ) -> _JSONInsertExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>>
    where Member._Element: SQL.QueryBindable {
        self.jsonb(append: path, value)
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
    @available(*, deprecated, renamed: "jsonb(append:_:)")
    public func jsonbAppend<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member._ElementRepresentation>
    ) -> _JSONInsertExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
        self.jsonb(append: path, value)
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
    @available(*, deprecated, renamed: "jsonb(append:_:)")
    public func jsonbAppend<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member.Wrapped._Element>
    ) -> _JSONInsertExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>>
    where Member.Wrapped: _JSONArrayRepresentation, Member.Wrapped._Element: SQL.QueryBindable {
        self.jsonb(append: path, value)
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

    @_documentation(visibility: private)
    @available(*, deprecated, renamed: "jsonb(append:_:)")
    public func jsonbAppend<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member.Wrapped._ElementRepresentation>
    ) -> _JSONInsertExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>>
    where Member.Wrapped: _JSONArrayRepresentation {
        self.jsonb(append: path, value)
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

    @available(*, deprecated, renamed: "jsonb(remove:)")
    public func jsonbRemove<
        Context: _JSONPathMemberContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >
    ) -> _JSONRemoveExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
        self.jsonb(remove: path)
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

    @available(*, deprecated, renamed: "jsonb(remove:)")
    public func jsonbRemove<Context: _JSONPathElementContext, Member>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >
    ) -> _JSONRemoveExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
        self.jsonb(remove: path)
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

    @available(*, deprecated, renamed: "jsonb(replace:_:)")
    public func jsonbReplace<Context: _JSONPathMemberContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member.Wrapped>
    ) -> _JSONReplaceExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>>
    where Member: SQL::_OptionalProtocol, Member.Wrapped: SQL.QueryBindable {
        self.jsonb(replace: path, value)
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

    @available(*, deprecated, renamed: "jsonb(replace:_:)")
    public func jsonbReplace<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONReplaceExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
        self.jsonb(replace: path, value)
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

    @_disfavoredOverload
    @_documentation(visibility: private)
    @available(*, deprecated, renamed: "jsonb(replace:_:)")
    public func jsonbReplace<
        Context: _JSONPathMemberContext & _OptionalJSONPathContext,
        Member: SQL.QueryBindable
    >(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONReplaceExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
        self.jsonb(replace: path, value)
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

    @available(*, deprecated, renamed: "jsonb(append:)")
    public func jsonbAppend(
        _ value: some SQL.QueryExpression<QueryValue.QueryOutput.Element>
    ) -> _JSONInsertExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>>
    where QueryValue.QueryOutput.Element: SQL.QueryBindable {
        self.jsonb(append: value)
    }

    @_documentation(visibility: private)
    public func jsonb(
        append value: some SQL.Query.Expression<SQLite.JSONB.Representation<QueryValue.QueryOutput.Element>>
    ) -> _JSONInsertExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
        self.jsonb(append: \.self, value)
    }

    @_documentation(visibility: private)
    @available(*, deprecated, renamed: "jsonb(append:)")
    public func jsonbAppend(
        _ value: some SQL.QueryExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput.Element>>
    ) -> _JSONInsertExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
        self.jsonb(append: value)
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

    @available(*, deprecated, renamed: "jsonb(splice:_:)")
    public func jsonbArrayInsert<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>,
            SQLite.JSON.Path<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONArrayInsertExpression<SQLite.JSONB.Representation<QueryValue.QueryOutput>> {
        self.jsonb(splice: path, value)
    }
}

extension SQL.Query.Expression
where QueryValue: SQL::_OptionalProtocol, QueryValue.Wrapped: _AnyJSONRepresentable {
    public func json<Context, Member: SQL.Query.Representable>(
        extract path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue.Wrapped>, SQLite.JSON.Path<Context, Member>>
    ) -> some SQL.Query.Expression<Member._Optionalized> {
        _jsonExtract(path)
    }

    @available(*, deprecated, renamed: "json(extract:)")
    public func jsonExtract<Context, Member: SQL.QueryRepresentable>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue.Wrapped>, SQLite.JSON.Path<Context, Member>>
    ) -> some SQL.QueryExpression<Member._Optionalized> {
        self.json(extract: path)
    }

    public func json(
        group duplicates: SQLite.Duplicates,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSON.Representation<[QueryValue.Wrapped.QueryOutput?]>> {
        _jsonGroupArray(isDistinct: duplicates.isDistinct, order: Bool?.none, filter: filter)
    }

    @available(*, deprecated, message: "rewrite: json(group: $0 ? .removed : .kept, filter: $1)")
    public func jsonGroupArray(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSON.Representation<[QueryValue.Wrapped.QueryOutput?]>> {
        self.json(group: isDistinct ? .removed : .kept, filter: filter)
    }

    public func json(
        group duplicates: SQLite.Duplicates,
        order: some SQL.Query.Expression,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSON.Representation<[QueryValue.Wrapped.QueryOutput?]>> {
        _jsonGroupArray(isDistinct: duplicates.isDistinct, order: order, filter: filter)
    }

    @available(*, deprecated, message: "rewrite: json(group: $0 ? .removed : .kept, order: $1, filter: $2)")
    public func jsonGroupArray(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSON.Representation<[QueryValue.Wrapped.QueryOutput?]>> {
        self.json(group: isDistinct ? .removed : .kept, order: order, filter: filter)
    }
}

extension SQL.Query.Expression
where QueryValue: SQL::_OptionalProtocol, QueryValue.Wrapped: _AnyJSONRepresentable {
    public func jsonb<Context, Member: SQL.Query.Representable>(
        extract path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue.Wrapped>, SQLite.JSON.Path<Context, Member>>
    ) -> some SQL.Query.Expression<Member._Optionalized> {
        _jsonbExtract(path)
    }

    @available(*, deprecated, renamed: "jsonb(extract:)")
    public func jsonbExtract<Context, Member: SQL.QueryRepresentable>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue.Wrapped>, SQLite.JSON.Path<Context, Member>>
    ) -> some SQL.QueryExpression<Member._Optionalized> {
        self.jsonb(extract: path)
    }

    public func jsonb(
        group duplicates: SQLite.Duplicates,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSONB.Representation<[QueryValue.Wrapped.QueryOutput?]>> {
        _jsonbGroupArray(isDistinct: duplicates.isDistinct, order: Bool?.none, filter: filter)
    }

    @available(*, deprecated, message: "rewrite: jsonb(group: $0 ? .removed : .kept, filter: $1)")
    public func jsonbGroupArray(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONB.Representation<[QueryValue.Wrapped.QueryOutput?]>> {
        self.jsonb(group: isDistinct ? .removed : .kept, filter: filter)
    }

    public func jsonb(
        group duplicates: SQLite.Duplicates,
        order: some SQL.Query.Expression,
        filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
    ) -> some SQL.Query.Expression<SQLite.JSONB.Representation<[QueryValue.Wrapped.QueryOutput?]>> {
        _jsonbGroupArray(isDistinct: duplicates.isDistinct, order: order, filter: filter)
    }

    @available(*, deprecated, message: "rewrite: jsonb(group: $0 ? .removed : .kept, order: $1, filter: $2)")
    public func jsonbGroupArray(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONB.Representation<[QueryValue.Wrapped.QueryOutput?]>> {
        self.jsonb(group: isDistinct ? .removed : .kept, order: order, filter: filter)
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
            decode: Member.queryFragment(decoding:)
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
        _ function: ISO.`9075`.Fragment,
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, Root>, SQLite.JSON.Path<Context, Member>>
    ) -> ISO.`9075`.Fragment {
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
        isDistinct: Bool,
        order: (some SQL.Query.Expression)?,
        filter: (some SQL.Query.Expression<Bool>)?
    ) -> SQL.Query.Aggregate<Result> {
        SQL.Query.Aggregate(
            "json_group_array",
            distinct: isDistinct,
            ["json(\(argumentFragment))"],
            order: order?.queryFragment,
            filter: filter?.queryFragment
        )
    }

    private func _jsonbGroupArray<Result>(
        isDistinct: Bool,
        order: (some SQL.Query.Expression)?,
        filter: (some SQL.Query.Expression<Bool>)?
    ) -> SQL.Query.Aggregate<Result> {
        SQL.Query.Aggregate(
            "jsonb_group_array",
            distinct: isDistinct,
            ["jsonb(\(argumentFragment))"],
            order: order?.queryFragment,
            filter: filter?.queryFragment
        )
    }
}

private struct JSONFunctionExpression<QueryValue>: SQL.Query.Expression {
    let base: ISO.`9075`.Fragment
    let decode: (ISO.`9075`.Fragment) -> ISO.`9075`.Fragment
}

extension JSONFunctionExpression {
    var queryFragment: ISO.`9075`.Fragment {
        _isSelecting ? decode(base) : base
    }
}
