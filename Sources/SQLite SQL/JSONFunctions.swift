public import ISO_9075_Foundation
public import SQL

extension SQL.QueryExpression where QueryValue: _AnyJSONRepresentable {
    public func jsonExtract<Context, Member: SQL.QueryRepresentable>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >
    ) -> some SQL.QueryExpression<Member> {
        _jsonExtract(path)
    }

    @_documentation(visibility: private)
    public func jsonExtract<
        Context: _OptionalJSONPathContext,
        Member: SQL.QueryRepresentable
    >(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >
    ) -> some SQL.QueryExpression<Member._Optionalized> {
        _jsonExtract(path)
    }

    public func jsonGroupArray(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONRepresentation<[QueryValue.QueryOutput]>> {
        _jsonGroupArray(isDistinct: isDistinct, order: Bool?.none, filter: filter)
    }

    public func jsonGroupArray(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONRepresentation<[QueryValue.QueryOutput]>> {
        _jsonGroupArray(isDistinct: isDistinct, order: order, filter: filter)
    }
}

extension SQL.QueryExpression where QueryValue: _AnyJSONRepresentable {
    public func jsonbExtract<Context, Member: SQL.QueryRepresentable>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONBRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >
    ) -> some SQL.QueryExpression<Member> {
        _jsonbExtract(path)
    }

    @_documentation(visibility: private)
    public func jsonbExtract<
        Context: _OptionalJSONPathContext,
        Member: SQL.QueryRepresentable
    >(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONBRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >
    ) -> some SQL.QueryExpression<Member._Optionalized> {
        _jsonbExtract(path)
    }

    public func jsonbGroupArray(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONBRepresentation<[QueryValue.QueryOutput]>> {
        _jsonbGroupArray(isDistinct: isDistinct, order: Bool?.none, filter: filter)
    }

    public func jsonbGroupArray(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONBRepresentation<[QueryValue.QueryOutput]>> {
        _jsonbGroupArray(isDistinct: isDistinct, order: order, filter: filter)
    }
}

extension SQL.QueryExpression where QueryValue: _AnyJSONRepresentable {
    public func jsonSet<Context: _RequiredJSONPathContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONSetExpression<SQLite.JSONRepresentation<QueryValue.QueryOutput>> {
        _JSONSetExpression(
            function: "json_set",
            base: argumentFragment,
            arguments: [.jsonSetArguments("json_object", path, .jsonEncoded(value))]
        )
    }

    @_documentation(visibility: private)
    public func jsonSet<Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<_JSONPathCase, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONSetExpression<SQLite.JSONRepresentation<QueryValue.QueryOutput>> {
        _JSONSetExpression(
            function: "json_set",
            base: argumentFragment,
            arguments: [.jsonSetArguments("json_object", path, .jsonEncoded(value))]
        )
    }

    public func jsonInsert<Member: SQL.QueryBindable & SQL::_OptionalProtocol>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<_JSONPathMember, Member>
        >,
        _ value: some SQL.QueryExpression<Member.Wrapped>
    ) -> _JSONInsertExpression<SQLite.JSONRepresentation<QueryValue.QueryOutput>>
    where Member.Wrapped: SQL.QueryBindable {
        _JSONInsertExpression(
            function: "json_insert",
            base: argumentFragment,
            arguments: [.jsonArguments(path, .jsonEncoded(value))]
        )
    }

    public func jsonAppend<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member._Element>
    ) -> _JSONInsertExpression<SQLite.JSONRepresentation<QueryValue.QueryOutput>>
    where Member._Element: SQL.QueryBindable {
        _JSONInsertExpression(
            function: "json_insert",
            base: argumentFragment,
            arguments: [.jsonArguments(path, appending: "[#]", .jsonEncoded(value))]
        )
    }

    @_documentation(visibility: private)
    public func jsonAppend<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member._ElementRepresentation>
    ) -> _JSONInsertExpression<SQLite.JSONRepresentation<QueryValue.QueryOutput>> {
        _JSONInsertExpression(
            function: "json_insert",
            base: argumentFragment,
            arguments: [.jsonArguments(path, appending: "[#]", .jsonEncoded(value))]
        )
    }

    @_documentation(visibility: private)
    public func jsonAppend<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member.Wrapped._Element>
    ) -> _JSONInsertExpression<SQLite.JSONRepresentation<QueryValue.QueryOutput>>
    where Member.Wrapped: _JSONArrayRepresentation, Member.Wrapped._Element: SQL.QueryBindable {
        _JSONInsertExpression(
            function: "json_insert",
            base: argumentFragment,
            arguments: [.jsonArguments(path, appending: "[#]", .jsonEncoded(value))]
        )
    }

    @_documentation(visibility: private)
    public func jsonAppend<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member.Wrapped._ElementRepresentation>
    ) -> _JSONInsertExpression<SQLite.JSONRepresentation<QueryValue.QueryOutput>>
    where Member.Wrapped: _JSONArrayRepresentation {
        _JSONInsertExpression(
            function: "json_insert",
            base: argumentFragment,
            arguments: [.jsonArguments(path, appending: "[#]", .jsonEncoded(value))]
        )
    }

    public func jsonRemove<
        Context: _JSONPathMemberContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >
    ) -> _JSONRemoveExpression<SQLite.JSONRepresentation<QueryValue.QueryOutput>> {
        _JSONRemoveExpression(
            function: "json_remove",
            base: argumentFragment,
            arguments: [.jsonArguments(path)]
        )
    }

    public func jsonRemove<Context: _JSONPathElementContext, Member>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >
    ) -> _JSONRemoveExpression<SQLite.JSONRepresentation<QueryValue.QueryOutput>> {
        _JSONRemoveExpression(
            function: "json_remove",
            base: argumentFragment,
            arguments: [.jsonArguments(path)]
        )
    }

    public func jsonReplace<Context: _JSONPathMemberContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member.Wrapped>
    ) -> _JSONReplaceExpression<SQLite.JSONRepresentation<QueryValue.QueryOutput>>
    where Member: SQL::_OptionalProtocol, Member.Wrapped: SQL.QueryBindable {
        _JSONReplaceExpression(
            function: "json_replace",
            base: argumentFragment,
            arguments: [.jsonArguments(path, .jsonEncoded(value))]
        )
    }

    public func jsonReplace<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONReplaceExpression<SQLite.JSONRepresentation<QueryValue.QueryOutput>> {
        _JSONReplaceExpression(
            function: "json_replace",
            base: argumentFragment,
            arguments: [.jsonArguments(path, .jsonEncoded(value))]
        )
    }

    @_disfavoredOverload
    @_documentation(visibility: private)
    public func jsonReplace<
        Context: _JSONPathMemberContext & _OptionalJSONPathContext,
        Member: SQL.QueryBindable
    >(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONReplaceExpression<SQLite.JSONRepresentation<QueryValue.QueryOutput>> {
        _JSONReplaceExpression(
            function: "json_replace",
            base: argumentFragment,
            arguments: [.jsonArguments(path, .jsonEncoded(value))]
        )
    }
}

extension SQL.QueryExpression
where QueryValue: _AnyJSONRepresentable & _JSONArrayRepresentation {
    public func jsonArrayLength() -> some SQL.QueryExpression<Int> {
        SQL.Expression("json_array_length(\(argumentFragment))")
    }
}

extension SQL.QueryExpression where QueryValue: _AnyJSONRepresentable {
    public func jsonArrayLength<Context, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>
    ) -> some SQL.QueryExpression<Int> {
        _jsonArrayLength(path)
    }

    @_documentation(visibility: private)
    public func jsonArrayLength<
        Context: _OptionalJSONPathContext,
        Member: _JSONArrayRepresentation
    >(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>
    ) -> some SQL.QueryExpression<Int?> {
        _jsonArrayLength(path)
    }

    @_documentation(visibility: private)
    public func jsonArrayLength<Context, Member: SQL::_OptionalProtocol>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>
    ) -> some SQL.QueryExpression<Int?>
    where Member.Wrapped: _JSONArrayRepresentation {
        _jsonArrayLength(path)
    }
}

extension SQL.QueryExpression
where
    QueryValue: _AnyJSONRepresentable,
    QueryValue.QueryOutput: RangeReplaceableCollection,
    QueryValue.QueryOutput.Element: Codable
{
    public func jsonAppend(
        _ value: some SQL.QueryExpression<QueryValue.QueryOutput.Element>
    ) -> _JSONInsertExpression<SQLite.JSONRepresentation<QueryValue.QueryOutput>>
    where QueryValue.QueryOutput.Element: SQL.QueryBindable {
        jsonAppend(\.self, value)
    }

    @_documentation(visibility: private)
    public func jsonAppend(
        _ value: some SQL.QueryExpression<SQLite.JSONRepresentation<QueryValue.QueryOutput.Element>>
    ) -> _JSONInsertExpression<SQLite.JSONRepresentation<QueryValue.QueryOutput>> {
        jsonAppend(\.self, value)
    }
}

extension SQL.QueryExpression where QueryValue: _AnyJSONRepresentable {
    public func jsonArrayInsert<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONArrayInsertExpression<SQLite.JSONRepresentation<QueryValue.QueryOutput>> {
        _JSONArrayInsertExpression(
            function: "json_array_insert",
            base: argumentFragment,
            arguments: [.jsonArguments(path, .jsonEncoded(value))]
        )
    }
}

extension SQL.QueryExpression where QueryValue: _AnyJSONRepresentable {
    public func jsonbSet<Context: _RequiredJSONPathContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONBRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONSetExpression<SQLite.JSONBRepresentation<QueryValue.QueryOutput>> {
        _JSONSetExpression(
            function: "jsonb_set",
            base: argumentFragment,
            arguments: [.jsonSetArguments("jsonb_object", path, .jsonEncoded(value))]
        )
    }

    @_documentation(visibility: private)
    public func jsonbSet<Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONBRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<_JSONPathCase, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONSetExpression<SQLite.JSONBRepresentation<QueryValue.QueryOutput>> {
        _JSONSetExpression(
            function: "jsonb_set",
            base: argumentFragment,
            arguments: [.jsonSetArguments("jsonb_object", path, .jsonEncoded(value))]
        )
    }

    public func jsonbInsert<Member: SQL.QueryBindable & SQL::_OptionalProtocol>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONBRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<_JSONPathMember, Member>
        >,
        _ value: some SQL.QueryExpression<Member.Wrapped>
    ) -> _JSONInsertExpression<SQLite.JSONBRepresentation<QueryValue.QueryOutput>>
    where Member.Wrapped: SQL.QueryBindable {
        _JSONInsertExpression(
            function: "jsonb_insert",
            base: argumentFragment,
            arguments: [.jsonArguments(path, .jsonEncoded(value))]
        )
    }

    public func jsonbAppend<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONBRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member._Element>
    ) -> _JSONInsertExpression<SQLite.JSONBRepresentation<QueryValue.QueryOutput>>
    where Member._Element: SQL.QueryBindable {
        _JSONInsertExpression(
            function: "jsonb_insert",
            base: argumentFragment,
            arguments: [.jsonArguments(path, appending: "[#]", .jsonEncoded(value))]
        )
    }

    @_documentation(visibility: private)
    public func jsonbAppend<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONBRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member._ElementRepresentation>
    ) -> _JSONInsertExpression<SQLite.JSONBRepresentation<QueryValue.QueryOutput>> {
        _JSONInsertExpression(
            function: "jsonb_insert",
            base: argumentFragment,
            arguments: [.jsonArguments(path, appending: "[#]", .jsonEncoded(value))]
        )
    }

    @_documentation(visibility: private)
    public func jsonbAppend<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONBRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member.Wrapped._Element>
    ) -> _JSONInsertExpression<SQLite.JSONBRepresentation<QueryValue.QueryOutput>>
    where Member.Wrapped: _JSONArrayRepresentation, Member.Wrapped._Element: SQL.QueryBindable {
        _JSONInsertExpression(
            function: "jsonb_insert",
            base: argumentFragment,
            arguments: [.jsonArguments(path, appending: "[#]", .jsonEncoded(value))]
        )
    }

    @_documentation(visibility: private)
    public func jsonbAppend<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONBRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member.Wrapped._ElementRepresentation>
    ) -> _JSONInsertExpression<SQLite.JSONBRepresentation<QueryValue.QueryOutput>>
    where Member.Wrapped: _JSONArrayRepresentation {
        _JSONInsertExpression(
            function: "jsonb_insert",
            base: argumentFragment,
            arguments: [.jsonArguments(path, appending: "[#]", .jsonEncoded(value))]
        )
    }

    public func jsonbRemove<
        Context: _JSONPathMemberContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONBRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >
    ) -> _JSONRemoveExpression<SQLite.JSONBRepresentation<QueryValue.QueryOutput>> {
        _JSONRemoveExpression(
            function: "jsonb_remove",
            base: argumentFragment,
            arguments: [.jsonArguments(path)]
        )
    }

    public func jsonbRemove<Context: _JSONPathElementContext, Member>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONBRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >
    ) -> _JSONRemoveExpression<SQLite.JSONBRepresentation<QueryValue.QueryOutput>> {
        _JSONRemoveExpression(
            function: "jsonb_remove",
            base: argumentFragment,
            arguments: [.jsonArguments(path)]
        )
    }

    public func jsonbReplace<Context: _JSONPathMemberContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONBRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member.Wrapped>
    ) -> _JSONReplaceExpression<SQLite.JSONBRepresentation<QueryValue.QueryOutput>>
    where Member: SQL::_OptionalProtocol, Member.Wrapped: SQL.QueryBindable {
        _JSONReplaceExpression(
            function: "jsonb_replace",
            base: argumentFragment,
            arguments: [.jsonArguments(path, .jsonEncoded(value))]
        )
    }

    public func jsonbReplace<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONBRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONReplaceExpression<SQLite.JSONBRepresentation<QueryValue.QueryOutput>> {
        _JSONReplaceExpression(
            function: "jsonb_replace",
            base: argumentFragment,
            arguments: [.jsonArguments(path, .jsonEncoded(value))]
        )
    }

    @_disfavoredOverload
    @_documentation(visibility: private)
    public func jsonbReplace<
        Context: _JSONPathMemberContext & _OptionalJSONPathContext,
        Member: SQL.QueryBindable
    >(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONBRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONReplaceExpression<SQLite.JSONBRepresentation<QueryValue.QueryOutput>> {
        _JSONReplaceExpression(
            function: "jsonb_replace",
            base: argumentFragment,
            arguments: [.jsonArguments(path, .jsonEncoded(value))]
        )
    }
}

extension SQL.QueryExpression
where
    QueryValue: _AnyJSONRepresentable,
    QueryValue.QueryOutput: RangeReplaceableCollection,
    QueryValue.QueryOutput.Element: Codable
{
    public func jsonbAppend(
        _ value: some SQL.QueryExpression<QueryValue.QueryOutput.Element>
    ) -> _JSONInsertExpression<SQLite.JSONBRepresentation<QueryValue.QueryOutput>>
    where QueryValue.QueryOutput.Element: SQL.QueryBindable {
        jsonbAppend(\.self, value)
    }

    @_documentation(visibility: private)
    public func jsonbAppend(
        _ value: some SQL.QueryExpression<SQLite.JSONBRepresentation<QueryValue.QueryOutput.Element>>
    ) -> _JSONInsertExpression<SQLite.JSONBRepresentation<QueryValue.QueryOutput>> {
        jsonbAppend(\.self, value)
    }
}

extension SQL.QueryExpression where QueryValue: _AnyJSONRepresentable {
    public func jsonbArrayInsert<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<
            SQLite.JSONPath<_JSONPathRoot, SQLite.JSONBRepresentation<QueryValue.QueryOutput>>,
            SQLite.JSONPath<Context, Member>
        >,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONArrayInsertExpression<SQLite.JSONBRepresentation<QueryValue.QueryOutput>> {
        _JSONArrayInsertExpression(
            function: "jsonb_array_insert",
            base: argumentFragment,
            arguments: [.jsonArguments(path, .jsonEncoded(value))]
        )
    }
}

extension SQL.QueryExpression
where QueryValue: SQL::_OptionalProtocol, QueryValue.Wrapped: _AnyJSONRepresentable {
    public func jsonExtract<Context, Member: SQL.QueryRepresentable>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue.Wrapped>, SQLite.JSONPath<Context, Member>>
    ) -> some SQL.QueryExpression<Member._Optionalized> {
        _jsonExtract(path)
    }

    public func jsonGroupArray(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONRepresentation<[QueryValue.Wrapped.QueryOutput?]>> {
        _jsonGroupArray(isDistinct: isDistinct, order: Bool?.none, filter: filter)
    }

    public func jsonGroupArray(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONRepresentation<[QueryValue.Wrapped.QueryOutput?]>> {
        _jsonGroupArray(isDistinct: isDistinct, order: order, filter: filter)
    }
}

extension SQL.QueryExpression
where QueryValue: SQL::_OptionalProtocol, QueryValue.Wrapped: _AnyJSONRepresentable {
    public func jsonbExtract<Context, Member: SQL.QueryRepresentable>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue.Wrapped>, SQLite.JSONPath<Context, Member>>
    ) -> some SQL.QueryExpression<Member._Optionalized> {
        _jsonbExtract(path)
    }

    public func jsonbGroupArray(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONBRepresentation<[QueryValue.Wrapped.QueryOutput?]>> {
        _jsonbGroupArray(isDistinct: isDistinct, order: Bool?.none, filter: filter)
    }

    public func jsonbGroupArray(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONBRepresentation<[QueryValue.Wrapped.QueryOutput?]>> {
        _jsonbGroupArray(isDistinct: isDistinct, order: order, filter: filter)
    }
}

extension SQL.QueryExpression {
    fileprivate var argumentFragment: ISO.`9075`.Fragment {
        $_isSelecting.withValue(false) { queryFragment }
    }

    private func _jsonExtract<Root, Context, Member: SQL.QueryRepresentable, Result>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, Root>, SQLite.JSONPath<Context, Member>>
    ) -> SQL.Expression<Result> {
        SQL.Expression(_jsonExtract("json_extract", path))
    }

    private func _jsonbExtract<Root, Context, Member: SQL.QueryRepresentable, Result>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, Root>, SQLite.JSONPath<Context, Member>>
    ) -> JSONFunctionExpression<Result> {
        JSONFunctionExpression(
            base: _jsonExtract("jsonb_extract", path),
            decode: Member.queryFragment(decoding:)
        )
    }

    private func _jsonArrayLength<Root, Context, Member, Result>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, Root>, SQLite.JSONPath<Context, Member>>
    ) -> SQL.Expression<Result> {
        SQL.Expression(
            """
            json_array_length(\
            \(argumentFragment), \
            \(text: SQLite.JSONPath()[keyPath: path].pathString)\
            )
            """
        )
    }

    private func _jsonExtract<Root, Context, Member: SQL.QueryRepresentable>(
        _ function: ISO.`9075`.Fragment,
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, Root>, SQLite.JSONPath<Context, Member>>
    ) -> ISO.`9075`.Fragment {
        Member._queryFragment(
            jsonDecoding: """
                \(function)(\
                \(argumentFragment), \
                \(text: SQLite.JSONPath()[keyPath: path].pathString)\
                )
                """
        )
    }

    private func _jsonGroupArray<Result>(
        isDistinct: Bool,
        order: (some SQL.QueryExpression)?,
        filter: (some SQL.QueryExpression<Bool>)?
    ) -> SQL.AggregateFunctionExpression<Result> {
        SQL.AggregateFunctionExpression(
            "json_group_array",
            distinct: isDistinct,
            ["json(\(argumentFragment))"],
            order: order?.queryFragment,
            filter: filter?.queryFragment
        )
    }

    private func _jsonbGroupArray<Result>(
        isDistinct: Bool,
        order: (some SQL.QueryExpression)?,
        filter: (some SQL.QueryExpression<Bool>)?
    ) -> SQL.AggregateFunctionExpression<Result> {
        SQL.AggregateFunctionExpression(
            "jsonb_group_array",
            distinct: isDistinct,
            ["jsonb(\(argumentFragment))"],
            order: order?.queryFragment,
            filter: filter?.queryFragment
        )
    }
}

extension SQL.QueryExpression where QueryValue: Codable & SQL.QueryBindable {
    @_disfavoredOverload
    public func jsonGroupArray(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONRepresentation<[QueryValue]>> {
        SQL.AggregateFunctionExpression(
            "json_group_array",
            distinct: isDistinct,
            [queryFragment],
            filter: filter?.queryFragment
        )
    }

    public func jsonGroupArray(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONRepresentation<[QueryValue]>> {
        SQL.AggregateFunctionExpression(
            "json_group_array",
            distinct: isDistinct,
            [queryFragment],
            order: order.queryFragment,
            filter: filter?.queryFragment
        )
    }
}

extension SQL.QueryExpression where QueryValue: Codable & SQL.QueryBindable {
    @_disfavoredOverload
    public func jsonbGroupArray(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONBRepresentation<[QueryValue]>> {
        SQL.AggregateFunctionExpression(
            "jsonb_group_array",
            distinct: isDistinct,
            [queryFragment],
            filter: filter?.queryFragment
        )
    }

    public func jsonbGroupArray(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONBRepresentation<[QueryValue]>> {
        SQL.AggregateFunctionExpression(
            "jsonb_group_array",
            distinct: isDistinct,
            [queryFragment],
            order: order.queryFragment,
            filter: filter?.queryFragment
        )
    }
}

extension SQL.TableDefinition where QueryValue: Codable {
    @_disfavoredOverload
    public func jsonGroupArray(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONRepresentation<[QueryValue]>> {
        SQL.AggregateFunctionExpression(
            "json_group_array",
            distinct: isDistinct,
            [jsonObject().queryFragment],
            filter: filter?.queryFragment
        )
    }

    @_disfavoredOverload
    public func jsonGroupArray(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONRepresentation<[QueryValue]>> {
        SQL.AggregateFunctionExpression(
            "json_group_array",
            distinct: isDistinct,
            [jsonObject().queryFragment],
            order: order.queryFragment,
            filter: filter?.queryFragment
        )
    }
}

extension SQL.TableDefinition where QueryValue: Codable {
    @_disfavoredOverload
    public func jsonbGroupArray(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONBRepresentation<[QueryValue]>> {
        SQL.AggregateFunctionExpression(
            "jsonb_group_array",
            distinct: isDistinct,
            [jsonbObject().queryFragment],
            filter: filter?.queryFragment
        )
    }

    @_disfavoredOverload
    public func jsonbGroupArray(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONBRepresentation<[QueryValue]>> {
        SQL.AggregateFunctionExpression(
            "jsonb_group_array",
            distinct: isDistinct,
            [jsonbObject().queryFragment],
            order: order.queryFragment,
            filter: filter?.queryFragment
        )
    }
}

extension SQL.TableDefinition where QueryValue: SQL::_OptionalProtocol & Codable {
    public func jsonGroupArray<Wrapped: Codable>(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONRepresentation<[Wrapped]>>
    where QueryValue == Wrapped? {
        let rowFilter = rowid.isNot(nil)
        let filterQueryFragment =
            if let filter {
                rowFilter.and(filter).queryFragment
            } else {
                rowFilter.queryFragment
            }
        return _jsonGroupArray(isDistinct: isDistinct, order: nil, filter: filterQueryFragment)
    }

    public func jsonGroupArray<Wrapped: Codable>(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONRepresentation<[Wrapped]>>
    where QueryValue == Wrapped? {
        let rowFilter = rowid.isNot(nil)
        let filterQueryFragment =
            if let filter {
                rowFilter.and(filter).queryFragment
            } else {
                rowFilter.queryFragment
            }
        return _jsonGroupArray(
            isDistinct: isDistinct,
            order: order.queryFragment,
            filter: filterQueryFragment
        )
    }

    fileprivate func _jsonGroupArray<Wrapped: Codable>(
        isDistinct: Bool,
        order: ISO.`9075`.Fragment?,
        filter: ISO.`9075`.Fragment?
    ) -> SQL.AggregateFunctionExpression<SQLite.JSONRepresentation<[Wrapped]>>
    where QueryValue == Wrapped? {
        SQL.AggregateFunctionExpression(
            "json_group_array",
            distinct: isDistinct,
            [QueryValue.columns.jsonObject().queryFragment],
            order: order,
            filter: filter
        )
    }
}

extension SQL.TableDefinition where QueryValue: SQL::_OptionalProtocol & Codable {
    public func jsonbGroupArray<Wrapped: Codable>(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONBRepresentation<[Wrapped]>>
    where QueryValue == Wrapped? {
        let rowFilter = rowid.isNot(nil)
        let filterQueryFragment =
            if let filter {
                rowFilter.and(filter).queryFragment
            } else {
                rowFilter.queryFragment
            }
        return _jsonbGroupArray(isDistinct: isDistinct, order: nil, filter: filterQueryFragment)
    }

    public func jsonbGroupArray<Wrapped: Codable>(
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<SQLite.JSONBRepresentation<[Wrapped]>>
    where QueryValue == Wrapped? {
        let rowFilter = rowid.isNot(nil)
        let filterQueryFragment =
            if let filter {
                rowFilter.and(filter).queryFragment
            } else {
                rowFilter.queryFragment
            }
        return _jsonbGroupArray(
            isDistinct: isDistinct,
            order: order.queryFragment,
            filter: filterQueryFragment
        )
    }

    fileprivate func _jsonbGroupArray<Wrapped: Codable>(
        isDistinct: Bool,
        order: ISO.`9075`.Fragment?,
        filter: ISO.`9075`.Fragment?
    ) -> SQL.AggregateFunctionExpression<SQLite.JSONBRepresentation<[Wrapped]>>
    where QueryValue == Wrapped? {
        SQL.AggregateFunctionExpression(
            "jsonb_group_array",
            distinct: isDistinct,
            [QueryValue.columns.jsonbObject().queryFragment],
            order: order,
            filter: filter
        )
    }
}

extension SQL.TableDefinition where QueryValue: Codable {
    public func jsonObject() -> some SQL.QueryExpression<SQLite.JSONRepresentation<QueryValue>> {
        SQL.QueryFunction("json_object", SQL.Expression(_jsonObjectArguments))
    }

    fileprivate var _jsonObjectArguments: ISO.`9075`.Fragment {
        $_isSelecting.withValue(false) {
            Self.allColumns
                .map { "\(text: $0.name), \($0.jsonEncoding($0.queryFragment))" as ISO.`9075`.Fragment }
                .joined(separator: ", ")
        }
    }
}

extension SQL.TableDefinition where QueryValue: Codable {
    public func jsonbObject() -> some SQL.QueryExpression<SQLite.JSONBRepresentation<QueryValue>> {
        SQL.QueryFunction("jsonb_object", SQL.Expression(_jsonObjectArguments))
    }
}

extension Optional.TableColumns where QueryValue: Codable {
    public func jsonObject() -> some SQL.QueryExpression<SQLite.JSONRepresentation<Wrapped>?> {
        SQL.Case().when(rowid.isNot(nil), then: Wrapped.columns.jsonObject())
    }
}

extension Optional.TableColumns where QueryValue: Codable {
    public func jsonbObject() -> some SQL.QueryExpression<SQLite.JSONBRepresentation<Wrapped>?> {
        SQL.Case().when(rowid.isNot(nil), then: Wrapped.columns.jsonbObject())
    }
}

extension SQLite {
    @dynamicMemberLookup
    public struct JSONPath<Context, QueryValue> {
        var components: [String] = []
        var caseName: String?

        var pathString: String {
            "$\(components.joined())"
        }

        public subscript<Member>(
            dynamicMember keyPath: KeyPath<
                QueryValue._Object.TableColumns, SQL.TableColumn<QueryValue._Object, Member>
            >
        ) -> SQLite.JSONPath<Context._Member, Member>
        where Context: _JSONPathContext, QueryValue: _JSONObjectRepresentation {
            SQLite.JSONPath<Context._Member, Member>(
                components: components + [.member(QueryValue._Object.columns[keyPath: keyPath].name)]
            )
        }

        public subscript<Member>(
            dynamicMember keyPath: KeyPath<
                QueryValue._Object.TableColumns, SQL.TableColumn<QueryValue._Object, Member>
            >
        ) -> SQLite.JSONPath<Context._Member, Member.QueryOutput>
        where
            Context: _JSONPathContext,
            QueryValue: _JSONObjectRepresentation,
            Member.QueryOutput: SQL.QueryBindable
        {
            SQLite.JSONPath<Context._Member, Member.QueryOutput>(
                components: components + [.member(QueryValue._Object.columns[keyPath: keyPath].name)]
            )
        }

        public subscript<Member>(
            dynamicMember keyPath: KeyPath<
                QueryValue.Wrapped._Object.TableColumns, SQL.TableColumn<QueryValue.Wrapped._Object, Member>
            >
        ) -> SQLite.JSONPath<_JSONPathMember?, Member>
        where
            QueryValue: SQL::_OptionalProtocol,
            QueryValue.Wrapped: _JSONObjectRepresentation
        {
            SQLite.JSONPath<_JSONPathMember?, Member>(
                components: components + [.member(QueryValue.Wrapped._Object.columns[keyPath: keyPath].name)]
            )
        }

        public subscript<Member>(
            dynamicMember keyPath: KeyPath<
                QueryValue.Wrapped._Object.TableColumns, SQL.TableColumn<QueryValue.Wrapped._Object, Member>
            >
        ) -> SQLite.JSONPath<_JSONPathMember?, Member.QueryOutput>
        where
            QueryValue: SQL::_OptionalProtocol,
            QueryValue.Wrapped: _JSONObjectRepresentation,
            Member.QueryOutput: SQL.QueryBindable
        {
            SQLite.JSONPath<_JSONPathMember?, Member.QueryOutput>(
                components: components + [.member(QueryValue.Wrapped._Object.columns[keyPath: keyPath].name)]
            )
        }

        public subscript(_ index: Int) -> SQLite.JSONPath<Context._Element, QueryValue._ElementRepresentation>
        where Context: _JSONPathContext, QueryValue: _JSONArrayRepresentation {
            SQLite.JSONPath<Context._Element, QueryValue._ElementRepresentation>(
                components: components + [.index(index)]
            )
        }

        public subscript(_ index: Int) -> SQLite.JSONPath<Context._Element, QueryValue._Element>
        where
            Context: _JSONPathContext,
            QueryValue: _JSONArrayRepresentation,
            QueryValue._Element: SQL.QueryBindable
        {
            SQLite.JSONPath<Context._Element, QueryValue._Element>(components: components + [.index(index)])
        }

        public subscript(
            _ index: Int
        ) -> SQLite.JSONPath<_JSONPathElement?, QueryValue.Wrapped._ElementRepresentation>
        where
            QueryValue: SQL::_OptionalProtocol,
            QueryValue.Wrapped: _JSONArrayRepresentation
        {
            SQLite.JSONPath<_JSONPathElement?, QueryValue.Wrapped._ElementRepresentation>(
                components: components + [.index(index)]
            )
        }

        public subscript(_ index: Int) -> SQLite.JSONPath<_JSONPathElement?, QueryValue.Wrapped._Element>
        where
            QueryValue: SQL::_OptionalProtocol,
            QueryValue.Wrapped: _JSONArrayRepresentation,
            QueryValue.Wrapped._Element: SQL.QueryBindable
        {
            SQLite.JSONPath<_JSONPathElement?, QueryValue.Wrapped._Element>(
                components: components + [.index(index)]
            )
        }

        public subscript<Object: SQL.Table & Codable, Member: SQL.Table & Codable>(
            dynamicMember keyPath: KeyPath<Object.TableColumns, SQL.ColumnGroup<Object, Member>>
        ) -> SQLite.JSONPath<Context._Member, SQLite.JSONRepresentation<Member>>
        where
            Context: _JSONPathContext,
            QueryValue == SQLite.JSONRepresentation<Object>,
            Member.QueryOutput == Member,
            Member._Optionalized == Member?
        {
            SQLite.JSONPath<Context._Member, SQLite.JSONRepresentation<Member>>(
                components: components + [.member(Object.columns[keyPath: keyPath].groupName)]
            )
        }

        public subscript<Object: SQL.Table & Codable, Member: SQL.Table & Codable>(
            dynamicMember keyPath: KeyPath<Object.TableColumns, SQL.ColumnGroup<Object, Member?>>
        ) -> SQLite.JSONPath<Context._Member, SQLite.JSONRepresentation<Member>?>
        where
            Context: _JSONPathContext,
            QueryValue == SQLite.JSONRepresentation<Object>,
            Member.QueryOutput == Member
        {
            SQLite.JSONPath<Context._Member, SQLite.JSONRepresentation<Member>?>(
                components: components + [.member(Object.columns[keyPath: keyPath].groupName)]
            )
        }

        public subscript<Object: SQL.Table & Codable, Member: SQL.Table & Codable>(
            dynamicMember keyPath: KeyPath<Object.TableColumns, SQL.ColumnGroup<Object, Member>>
        ) -> SQLite.JSONPath<Context._Member, SQLite.JSONBRepresentation<Member>>
        where
            Context: _JSONPathContext,
            QueryValue == SQLite.JSONBRepresentation<Object>,
            Member.QueryOutput == Member,
            Member._Optionalized == Member?
        {
            SQLite.JSONPath<Context._Member, SQLite.JSONBRepresentation<Member>>(
                components: components + [.member(Object.columns[keyPath: keyPath].groupName)]
            )
        }

        public subscript<Object: SQL.Table & Codable, Member: SQL.Table & Codable>(
            dynamicMember keyPath: KeyPath<Object.TableColumns, SQL.ColumnGroup<Object, Member?>>
        ) -> SQLite.JSONPath<Context._Member, SQLite.JSONBRepresentation<Member>?>
        where
            Context: _JSONPathContext,
            QueryValue == SQLite.JSONBRepresentation<Object>,
            Member.QueryOutput == Member
        {
            SQLite.JSONPath<Context._Member, SQLite.JSONBRepresentation<Member>?>(
                components: components + [.member(Object.columns[keyPath: keyPath].groupName)]
            )
        }

        #if CasePaths
            public subscript<Member>(
                dynamicMember keyPath: KeyPath<
                    QueryValue._Object.TableColumns, SQL.CaseColumn<QueryValue._Object, Member>
                >
            ) -> SQLite.JSONPath<Context._Case, Member>
            where Context: _JSONPathContext, QueryValue: _JSONObjectRepresentation {
                let name = QueryValue._Object.columns[keyPath: keyPath].name
                return SQLite.JSONPath<Context._Case, Member>(
                    components: components + [.member(name)],
                    caseName: name
                )
            }

            public subscript<Member>(
                dynamicMember keyPath: KeyPath<
                    QueryValue._Object.TableColumns, SQL.CaseColumn<QueryValue._Object, Member>
                >
            ) -> SQLite.JSONPath<Context._Case, Member.QueryOutput>
            where
                Context: _JSONPathContext,
                QueryValue: _JSONObjectRepresentation,
                Member.QueryOutput: SQL.QueryBindable
            {
                let name = QueryValue._Object.columns[keyPath: keyPath].name
                return SQLite.JSONPath<Context._Case, Member.QueryOutput>(
                    components: components + [.member(name)],
                    caseName: name
                )
            }

            public subscript<Member>(
                dynamicMember keyPath: KeyPath<
                    QueryValue.Wrapped._Object.TableColumns, SQL.CaseColumn<QueryValue.Wrapped._Object, Member>
                >
            ) -> SQLite.JSONPath<_JSONPathCase?, Member>
            where
                QueryValue: SQL::_OptionalProtocol,
                QueryValue.Wrapped: _JSONObjectRepresentation
            {
                let name = QueryValue.Wrapped._Object.columns[keyPath: keyPath].name
                return SQLite.JSONPath<_JSONPathCase?, Member>(
                    components: components + [.member(name)],
                    caseName: name
                )
            }

            public subscript<Member>(
                dynamicMember keyPath: KeyPath<
                    QueryValue.Wrapped._Object.TableColumns, SQL.CaseColumn<QueryValue.Wrapped._Object, Member>
                >
            ) -> SQLite.JSONPath<_JSONPathCase?, Member.QueryOutput>
            where
                QueryValue: SQL::_OptionalProtocol,
                QueryValue.Wrapped: _JSONObjectRepresentation,
                Member.QueryOutput: SQL.QueryBindable
            {
                let name = QueryValue.Wrapped._Object.columns[keyPath: keyPath].name
                return SQLite.JSONPath<_JSONPathCase?, Member.QueryOutput>(
                    components: components + [.member(name)],
                    caseName: name
                )
            }

            public subscript<Object: SQL.Table & Codable, Member: SQL.Table & Codable>(
                dynamicMember keyPath: KeyPath<Object.TableColumns, SQL.CaseColumnGroup<Object, Member>>
            ) -> SQLite.JSONPath<Context._Case, SQLite.JSONRepresentation<Member>>
            where
                Context: _JSONPathContext,
                QueryValue == SQLite.JSONRepresentation<Object>,
                Member.QueryOutput == Member
            {
                let name = Object.columns[keyPath: keyPath].name
                return SQLite.JSONPath<Context._Case, SQLite.JSONRepresentation<Member>>(
                    components: components + [.member(name)],
                    caseName: name
                )
            }

            public subscript<Object: SQL.Table & Codable, Member: SQL.Table & Codable>(
                dynamicMember keyPath: KeyPath<Object.TableColumns, SQL.CaseColumnGroup<Object, Member>>
            ) -> SQLite.JSONPath<Context._Case, SQLite.JSONBRepresentation<Member>>
            where
                Context: _JSONPathContext,
                QueryValue == SQLite.JSONBRepresentation<Object>,
                Member.QueryOutput == Member
            {
                let name = Object.columns[keyPath: keyPath].name
                return SQLite.JSONPath<Context._Case, SQLite.JSONBRepresentation<Member>>(
                    components: components + [.member(name)],
                    caseName: name
                )
            }
        #endif
    }
}

private struct JSONFunctionExpression<QueryValue>: SQL.QueryExpression {
    let base: ISO.`9075`.Fragment
    let decode: (ISO.`9075`.Fragment) -> ISO.`9075`.Fragment

    var queryFragment: ISO.`9075`.Fragment {
        _isSelecting ? decode(base) : base
    }
}

private protocol _JSONMutationExpression: SQL.QueryExpression
where QueryValue: SQL.QueryRepresentable {
    var function: ISO.`9075`.Fragment { get }
    var base: ISO.`9075`.Fragment { get }
    var arguments: [ISO.`9075`.Fragment] { get }
    init(function: ISO.`9075`.Fragment, base: ISO.`9075`.Fragment, arguments: [ISO.`9075`.Fragment])
}

extension _JSONMutationExpression {
    public var queryFragment: ISO.`9075`.Fragment {
        let fragment: ISO.`9075`.Fragment =
            "\(function)(\(base), \(arguments.joined(separator: ", ")))"
        return _isSelecting ? QueryValue.queryFragment(decoding: fragment) : fragment
    }

    fileprivate func appending(_ argument: ISO.`9075`.Fragment) -> Self {
        Self(function: function, base: base, arguments: arguments + [argument])
    }
}

public struct _JSONInsertExpression<QueryValue: SQL.QueryRepresentable>: _JSONMutationExpression {
    let function: ISO.`9075`.Fragment
    let base: ISO.`9075`.Fragment
    let arguments: [ISO.`9075`.Fragment]
}

extension _JSONInsertExpression where QueryValue: _JSONRepresentable {
    public func jsonInsert<Member: SQL.QueryBindable & SQL::_OptionalProtocol>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<_JSONPathMember, Member>>,
        _ value: some SQL.QueryExpression<Member.Wrapped>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: SQL.QueryBindable {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    public func jsonAppend<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where Member._Element: SQL.QueryBindable {
        appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
    }

    public func jsonAppend<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue> {
        appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
    }

    public func jsonAppend<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member.Wrapped._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: _JSONArrayRepresentation, Member.Wrapped._Element: SQL.QueryBindable {
        appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
    }

    public func jsonAppend<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member.Wrapped._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: _JSONArrayRepresentation {
        appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
    }
}

extension _JSONInsertExpression
where QueryValue: _JSONRepresentable & _JSONArrayRepresentation {
    public func jsonAppend(
        _ value: some SQL.QueryExpression<QueryValue._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where QueryValue._Element: SQL.QueryBindable {
        jsonAppend(\.self, value)
    }

    public func jsonAppend(
        _ value: some SQL.QueryExpression<QueryValue._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue> {
        jsonAppend(\.self, value)
    }
}

extension _JSONInsertExpression where QueryValue: _JSONBRepresentable {
    public func jsonbInsert<Member: SQL.QueryBindable & SQL::_OptionalProtocol>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<_JSONPathMember, Member>>,
        _ value: some SQL.QueryExpression<Member.Wrapped>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: SQL.QueryBindable {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    public func jsonbAppend<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where Member._Element: SQL.QueryBindable {
        appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
    }

    public func jsonbAppend<Context: _RequiredJSONPathContext, Member: _JSONArrayRepresentation>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue> {
        appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
    }

    public func jsonbAppend<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member.Wrapped._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: _JSONArrayRepresentation, Member.Wrapped._Element: SQL.QueryBindable {
        appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
    }

    public func jsonbAppend<
        Context: _RequiredJSONPathContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member.Wrapped._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue>
    where Member.Wrapped: _JSONArrayRepresentation {
        appending(.jsonArguments(path, appending: "[#]", .jsonEncoded(value)))
    }
}

extension _JSONInsertExpression
where QueryValue: _JSONBRepresentable & _JSONArrayRepresentation {
    public func jsonbAppend(
        _ value: some SQL.QueryExpression<QueryValue._Element>
    ) -> _JSONInsertExpression<QueryValue>
    where QueryValue._Element: SQL.QueryBindable {
        jsonbAppend(\.self, value)
    }

    public func jsonbAppend(
        _ value: some SQL.QueryExpression<QueryValue._ElementRepresentation>
    ) -> _JSONInsertExpression<QueryValue> {
        jsonbAppend(\.self, value)
    }
}

public struct _JSONArrayInsertExpression<QueryValue: SQL.QueryRepresentable>: _JSONMutationExpression {
    let function: ISO.`9075`.Fragment
    let base: ISO.`9075`.Fragment
    let arguments: [ISO.`9075`.Fragment]
}

extension _JSONArrayInsertExpression where QueryValue: _JSONRepresentable {
    public func jsonArrayInsert<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONArrayInsertExpression<QueryValue> {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }
}

extension _JSONArrayInsertExpression where QueryValue: _JSONBRepresentable {
    public func jsonbArrayInsert<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONArrayInsertExpression<QueryValue> {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }
}

public struct _JSONRemoveExpression<QueryValue: SQL.QueryRepresentable>: _JSONMutationExpression {
    let function: ISO.`9075`.Fragment
    let base: ISO.`9075`.Fragment
    let arguments: [ISO.`9075`.Fragment]
}

extension _JSONRemoveExpression where QueryValue: _JSONRepresentable {
    public func jsonRemove<
        Context: _JSONPathMemberContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>
    ) -> _JSONRemoveExpression<QueryValue> {
        appending(.jsonArguments(path))
    }

    public func jsonRemove<Context: _JSONPathElementContext, Member>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>
    ) -> _JSONRemoveExpression<QueryValue> {
        appending(.jsonArguments(path))
    }
}

extension _JSONRemoveExpression where QueryValue: _JSONBRepresentable {
    public func jsonbRemove<
        Context: _JSONPathMemberContext,
        Member: SQL::_OptionalProtocol
    >(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>
    ) -> _JSONRemoveExpression<QueryValue> {
        appending(.jsonArguments(path))
    }

    public func jsonbRemove<Context: _JSONPathElementContext, Member>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>
    ) -> _JSONRemoveExpression<QueryValue> {
        appending(.jsonArguments(path))
    }
}

public struct _JSONReplaceExpression<QueryValue: SQL.QueryRepresentable>: _JSONMutationExpression {
    let function: ISO.`9075`.Fragment
    let base: ISO.`9075`.Fragment
    let arguments: [ISO.`9075`.Fragment]
}

extension _JSONReplaceExpression where QueryValue: _JSONRepresentable {
    public func jsonReplace<Context: _JSONPathMemberContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member.Wrapped>
    ) -> _JSONReplaceExpression<QueryValue>
    where Member: SQL::_OptionalProtocol, Member.Wrapped: SQL.QueryBindable {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    public func jsonReplace<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONReplaceExpression<QueryValue> {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    @_disfavoredOverload
    public func jsonReplace<
        Context: _JSONPathMemberContext & _OptionalJSONPathContext,
        Member: SQL.QueryBindable
    >(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONReplaceExpression<QueryValue> {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }
}

extension _JSONReplaceExpression where QueryValue: _JSONBRepresentable {
    public func jsonbReplace<Context: _JSONPathMemberContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member.Wrapped>
    ) -> _JSONReplaceExpression<QueryValue>
    where Member: SQL::_OptionalProtocol, Member.Wrapped: SQL.QueryBindable {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    public func jsonbReplace<Context: _JSONPathElementContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONReplaceExpression<QueryValue> {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }

    @_disfavoredOverload
    public func jsonbReplace<
        Context: _JSONPathMemberContext & _OptionalJSONPathContext,
        Member: SQL.QueryBindable
    >(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONReplaceExpression<QueryValue> {
        appending(.jsonArguments(path, .jsonEncoded(value)))
    }
}

public struct _JSONSetExpression<QueryValue: SQL.QueryRepresentable>: _JSONMutationExpression {
    let function: ISO.`9075`.Fragment
    let base: ISO.`9075`.Fragment
    let arguments: [ISO.`9075`.Fragment]
}

extension _JSONSetExpression where QueryValue: _JSONRepresentable {
    public func jsonSet<Context: _RequiredJSONPathContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONSetExpression<QueryValue> {
        appending(.jsonSetArguments("json_object", path, .jsonEncoded(value)))
    }

    public func jsonSet<Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<_JSONPathCase, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONSetExpression<QueryValue> {
        appending(.jsonSetArguments("json_object", path, .jsonEncoded(value)))
    }
}

extension _JSONSetExpression where QueryValue: _JSONBRepresentable {
    public func jsonbSet<Context: _RequiredJSONPathContext, Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<Context, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONSetExpression<QueryValue> {
        appending(.jsonSetArguments("jsonb_object", path, .jsonEncoded(value)))
    }

    public func jsonbSet<Member: SQL.QueryBindable>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, QueryValue>, SQLite.JSONPath<_JSONPathCase, Member>>,
        _ value: some SQL.QueryExpression<Member>
    ) -> _JSONSetExpression<QueryValue> {
        appending(.jsonSetArguments("jsonb_object", path, .jsonEncoded(value)))
    }
}

public enum _JSONPathRoot {}
public enum _JSONPathMember {}
public enum _JSONPathElement {}
public enum _JSONPathCase {}

public protocol _JSONPathContext {
    associatedtype _Member = _JSONPathMember
    associatedtype _Element = _JSONPathElement
    associatedtype _Case = _JSONPathCase
}

extension _JSONPathRoot: _JSONPathContext {}
extension _JSONPathMember: _JSONPathContext {}
extension _JSONPathElement: _JSONPathContext {}

extension _JSONPathCase: _JSONPathContext {
    public typealias _Member = _JSONPathMember?
    public typealias _Element = _JSONPathElement?
    public typealias _Case = _JSONPathCase?
}

extension Optional: _JSONPathContext {
    public typealias _Member = _JSONPathMember?
    public typealias _Element = _JSONPathElement?
    public typealias _Case = _JSONPathCase?
}

public protocol _OptionalJSONPathContext {}
extension Optional: _OptionalJSONPathContext {}
extension _JSONPathCase: _OptionalJSONPathContext {}

public protocol _RequiredJSONPathContext {}
extension _JSONPathRoot: _RequiredJSONPathContext {}
extension _JSONPathMember: _RequiredJSONPathContext {}
extension _JSONPathElement: _RequiredJSONPathContext {}

public protocol _JSONPathMemberContext {}
extension _JSONPathMember: _JSONPathMemberContext {}
extension _JSONPathCase: _JSONPathMemberContext {}
extension Optional: _JSONPathMemberContext where Wrapped == _JSONPathMember {}

public protocol _JSONPathElementContext {}
extension _JSONPathElement: _JSONPathElementContext {}
extension Optional: _JSONPathElementContext where Wrapped == _JSONPathElement {}

public protocol _JSONObjectRepresentation<_Object> {
    associatedtype _Object: SQL.Table
}

public protocol _AnyJSONRepresentable: SQL.QueryRepresentable where QueryOutput: Codable {}

public protocol _JSONRepresentable: _AnyJSONRepresentable {}
extension SQLite.JSONRepresentation: _JSONRepresentable {}

public protocol _JSONBRepresentable: _AnyJSONRepresentable {}

extension SQLite.JSONBRepresentation: _JSONBRepresentable {}

extension SQLite.JSONRepresentation: _JSONObjectRepresentation where QueryOutput: SQL.Table {
    public typealias _Object = QueryOutput
}

extension SQLite.JSONBRepresentation: _JSONObjectRepresentation where QueryOutput: SQL.Table {
    public typealias _Object = QueryOutput
}

public protocol _JSONArrayRepresentation<_Element, _ElementRepresentation> {
    associatedtype _Element: Codable
    associatedtype _ElementRepresentation: SQL.QueryRepresentable
}

public protocol _JSONDictionaryRepresentation<_Key, _Value> {
    associatedtype _Key: SQL.QueryRepresentable
    associatedtype _Value: Codable
    associatedtype _ValueRepresentation: SQL.QueryRepresentable
}

public protocol _DictionaryProtocol<Key, Value> {
    associatedtype Key: Hashable
    associatedtype Value
}

extension Dictionary: _DictionaryProtocol {}

extension SQLite.JSONRepresentation: _JSONArrayRepresentation
where QueryOutput: RangeReplaceableCollection, QueryOutput.Element: Codable {
    public typealias _Element = QueryOutput.Element
    public typealias _ElementRepresentation = SQLite.JSONRepresentation<QueryOutput.Element>
}

extension SQLite.JSONBRepresentation: _JSONArrayRepresentation
where QueryOutput: RangeReplaceableCollection, QueryOutput.Element: Codable {
    public typealias _Element = QueryOutput.Element
    public typealias _ElementRepresentation = SQLite.JSONBRepresentation<QueryOutput.Element>
}

extension SQLite.JSONRepresentation: _JSONDictionaryRepresentation
where QueryOutput: _DictionaryProtocol, QueryOutput.Key == String, QueryOutput.Value: Codable {
    public typealias _Key = String
    public typealias _Value = QueryOutput.Value
    public typealias _ValueRepresentation = SQLite.JSONRepresentation<QueryOutput.Value>
}

extension SQLite.JSONBRepresentation: _JSONDictionaryRepresentation
where QueryOutput: _DictionaryProtocol, QueryOutput.Key == String, QueryOutput.Value: Codable {
    public typealias _Key = String
    public typealias _Value = QueryOutput.Value
    public typealias _ValueRepresentation = SQLite.JSONBRepresentation<QueryOutput.Value>
}

extension ISO.`9075`.Fragment {
    fileprivate static func jsonEncoded<V: SQL.QueryRepresentable>(
        _ value: some SQL.QueryExpression<V>
    ) -> ISO.`9075`.Fragment {
        V._queryFragment(jsonEncoding: value.argumentFragment)
    }

    fileprivate static func jsonSetArguments<Root, Context, Member>(
        _ objectFunction: ISO.`9075`.Fragment,
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, Root>, SQLite.JSONPath<Context, Member>>,
        _ value: ISO.`9075`.Fragment
    ) -> ISO.`9075`.Fragment {
        let path = SQLite.JSONPath()[keyPath: path]
        guard let caseName = path.caseName
        else {
            return "\(text: path.pathString), \(value)"
        }
        return """
            \(text: "$" + path.components.dropLast().joined()), \
            \(objectFunction)(\(text: caseName), \(value))
            """
    }

    fileprivate static func jsonArguments<Root, Context, Member>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, Root>, SQLite.JSONPath<Context, Member>>,
        appending suffix: String = ""
    ) -> ISO.`9075`.Fragment {
        "\(text: SQLite.JSONPath()[keyPath: path].pathString + suffix)"
    }

    fileprivate static func jsonArguments<Root, Context, Member>(
        _ path: KeyPath<SQLite.JSONPath<_JSONPathRoot, Root>, SQLite.JSONPath<Context, Member>>,
        appending suffix: String = "",
        _ value: ISO.`9075`.Fragment
    ) -> ISO.`9075`.Fragment {
        "\(jsonArguments(path, appending: suffix)), \(value)"
    }
}

extension String {
    fileprivate static func member(_ name: String) -> String {
        let escaped =
            name
            .replacing("\\", with: "\\\\")
            .replacing("\"", with: "\\\"")
        return ".\"\(escaped)\""
    }

    fileprivate static func index(_ index: Int) -> String {
        index < 0 ? "[#\(index)]" : "[\(index)]"
    }
}
