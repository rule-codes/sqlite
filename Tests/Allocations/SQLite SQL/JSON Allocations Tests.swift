#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import ISO_9075_2
    import SQL
    import SQL_Macros
    import SQLite_SQL
    import Testing

    extension Allocations {
        @Test
        func `a member of a document is extracted`() {
            let json = Self.json
            let optional = Self.column(SQLite.JSON.Representation<Card>?.self)
            Self.record(
                "SQL.Query.Expression.json(extract: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>) where Member: SQL.Query.Representable, QueryValue: _AnyJSONRepresentable",
                expected: 7
            ) { Benchmark.consume(json.json(extract: \.title)) }
            Self.record(
                "SQL.Query.Expression.json(extract: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>) where Context: _OptionalJSONPathContext, Member: SQL.Query.Representable, QueryValue: _AnyJSONRepresentable",
                expected: 13
            ) { Benchmark.consume(json.json(extract: \.spare.author)) }
            Self.record(
                "SQL.Query.Expression.json(extract: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue.Wrapped>, SQLite.JSON.Path<Context, Member>>)",
                expected: 8
            ) { Benchmark.consume(optional.json(extract: \.title)) }
        }

        @Test
        func `a member of a binary document is extracted`() {
            let json = Self.jsonb
            let optional = Self.column(SQLite.JSONB.Representation<Card>?.self)
            Self.record(
                "SQL.Query.Expression.jsonb(extract: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>) where Member: SQL.Query.Representable, QueryValue: _AnyJSONRepresentable",
                expected: 14
            ) { Benchmark.consume(json.jsonb(extract: \.title)) }
            Self.record(
                "SQL.Query.Expression.jsonb(extract: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>) where Context: _OptionalJSONPathContext, Member: SQL.Query.Representable, QueryValue: _AnyJSONRepresentable",
                expected: 24
            ) { Benchmark.consume(json.jsonb(extract: \.spare.author)) }
            Self.record(
                "SQL.Query.Expression.jsonb(extract: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue.Wrapped>, SQLite.JSON.Path<Context, Member>>)",
                expected: 14
            ) { Benchmark.consume(optional.jsonb(extract: \.title)) }
        }

        @Test
        func `a document is changed`() {
            let json = Self.json
            let entry = SQLite.JSON.Representation(output: Meta(author: "q", stars: 1))
            let list = Self.column(SQLite.JSON.Representation<[String]>.self)
            let objects = Self.column(SQLite.JSON.Representation<[Meta]>.self)
            Self.record("SQL.Query.Expression.json(set:_:)", expected: 8) { Benchmark.consume(json.json(set: \.title, "t")) }
            Self.record("SQL.Query.Expression.json(insert:_:)", expected: 10) { Benchmark.consume(json.json(insert: \.subtitle, "c")) }
            Self.record(
                "SQL.Query.Expression.json(append: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member._Element>)",
                expected: 9
            ) { Benchmark.consume(json.json(append: \.tags, "w")) }
            Self.record(
                "SQL.Query.Expression.json(append: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member._ElementRepresentation>)",
                expected: 27
            ) { Benchmark.consume(json.json(append: \.history, entry)) }
            Self.record(
                "SQL.Query.Expression.json(append: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member.Wrapped._Element>)",
                expected: 10
            ) { Benchmark.consume(json.json(append: \.extra, "w")) }
            Self.record(
                "SQL.Query.Expression.json(append: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member.Wrapped._ElementRepresentation>)",
                expected: 27
            ) { Benchmark.consume(json.json(append: \.drafts, entry)) }
            Self.record(
                "SQL.Query.Expression.json(remove: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>) where Context: _JSONPathMemberContext, Member: SQL::_OptionalProtocol, QueryValue: _AnyJSONRepresentable",
                expected: 7
            ) { Benchmark.consume(json.json(remove: \.subtitle)) }
            Self.record(
                "SQL.Query.Expression.json(remove: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>) where Context: _JSONPathElementContext, QueryValue: _AnyJSONRepresentable",
                expected: 8
            ) { Benchmark.consume(json.json(remove: \.tags[0])) }
            Self.record(
                "SQL.Query.Expression.json(replace: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member.Wrapped>)",
                expected: 10
            ) { Benchmark.consume(json.json(replace: \.subtitle, "c")) }
            Self.record(
                "SQL.Query.Expression.json(replace: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member>)",
                expected: 10
            ) { Benchmark.consume(json.json(replace: \.tags[0], "w")) }
            Self.record("SQL.Query.Expression.json(append: some SQL.Query.Expression<QueryValue.QueryOutput.Element>)", expected: 7) {
                Benchmark.consume(list.json(append: "y"))
            }
            Self.record(
                "SQL.Query.Expression.json(append: some SQL.Query.Expression<SQLite.JSON.Representation<QueryValue.QueryOutput.Element>>)",
                expected: 24
            ) { Benchmark.consume(objects.json(append: entry)) }
            Self.record("SQL.Query.Expression.json(splice:_:)", expected: 10) { Benchmark.consume(json.json(splice: \.tags[1], "w")) }
        }

        @Test
        func `a binary document is changed`() {
            let json = Self.jsonb
            let entry = SQLite.JSON.Representation(output: Meta(author: "q", stars: 1))
            let binary = SQLite.JSONB.Representation(output: Meta(author: "q", stars: 1))
            let list = Self.column(SQLite.JSONB.Representation<[String]>.self)
            let objects = Self.column(SQLite.JSONB.Representation<[Meta]>.self)
            Self.record("SQL.Query.Expression.jsonb(set:_:)", expected: 8) { Benchmark.consume(json.jsonb(set: \.title, "t")) }
            Self.record("SQL.Query.Expression.jsonb(insert:_:)", expected: 10) { Benchmark.consume(json.jsonb(insert: \.subtitle, "c")) }
            Self.record(
                "SQL.Query.Expression.jsonb(append: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member._Element>)",
                expected: 9
            ) { Benchmark.consume(json.jsonb(append: \.tags, "w")) }
            Self.record(
                "SQL.Query.Expression.jsonb(append: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member._ElementRepresentation>)",
                expected: 27
            ) { Benchmark.consume(json.jsonb(append: \.history, entry)) }
            Self.record(
                "SQL.Query.Expression.jsonb(append: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member.Wrapped._Element>)",
                expected: 10
            ) { Benchmark.consume(json.jsonb(append: \.extra, "w")) }
            Self.record(
                "SQL.Query.Expression.jsonb(append: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member.Wrapped._ElementRepresentation>)",
                expected: 27
            ) { Benchmark.consume(json.jsonb(append: \.drafts, entry)) }
            Self.record(
                "SQL.Query.Expression.jsonb(remove: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>) where Context: _JSONPathMemberContext, Member: SQL::_OptionalProtocol, QueryValue: _AnyJSONRepresentable",
                expected: 7
            ) { Benchmark.consume(json.jsonb(remove: \.subtitle)) }
            Self.record(
                "SQL.Query.Expression.jsonb(remove: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>) where Context: _JSONPathElementContext, QueryValue: _AnyJSONRepresentable",
                expected: 8
            ) { Benchmark.consume(json.jsonb(remove: \.tags[0])) }
            Self.record(
                "SQL.Query.Expression.jsonb(replace: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member.Wrapped>)",
                expected: 10
            ) { Benchmark.consume(json.jsonb(replace: \.subtitle, "c")) }
            Self.record(
                "SQL.Query.Expression.jsonb(replace: KeyPath<SQLite.JSON.Path<_JSONPathRoot, SQLite.JSONB.Representation<QueryValue.QueryOutput>>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member>)",
                expected: 10
            ) { Benchmark.consume(json.jsonb(replace: \.tags[0], "w")) }
            Self.record("SQL.Query.Expression.jsonb(append: some SQL.Query.Expression<QueryValue.QueryOutput.Element>)", expected: 7) {
                Benchmark.consume(list.jsonb(append: "y"))
            }
            Self.record(
                "SQL.Query.Expression.jsonb(append: some SQL.Query.Expression<SQLite.JSONB.Representation<QueryValue.QueryOutput.Element>>)",
                expected: 23
            ) { Benchmark.consume(objects.jsonb(append: binary)) }
            Self.record("SQL.Query.Expression.jsonb(splice:_:)", expected: 10) { Benchmark.consume(json.jsonb(splice: \.tags[1], "w")) }
        }

        @Test
        func `a change of a document is changed further`() {
            let json = Self.json
            let entry = SQLite.JSON.Representation(output: Meta(author: "q", stars: 1))
            let inserted = json.json(insert: \.subtitle, "c")
            let words = Self.column(SQLite.JSON.Representation<[String]>.self).json(append: "y")
            let objects = Self.column(SQLite.JSON.Representation<[Meta]>.self).json(append: entry)
            let spliced = json.json(splice: \.tags[1], "w")
            let removed = json.json(remove: \.subtitle)
            let replaced = json.json(replace: \.subtitle, "c")
            let set = json.json(set: \.title, "t")
            Self.record("_JSONArrayInsertExpression.json(splice:_:)", expected: 9) { Benchmark.consume(spliced.json(splice: \.tags[1], "v")) }
            Self.record("_JSONInsertExpression.json(insert:_:)", expected: 9) { Benchmark.consume(inserted.json(insert: \.subtitle, "c")) }
            Self.record(
                "_JSONInsertExpression.json(append: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member._Element>)",
                expected: 8
            ) { Benchmark.consume(inserted.json(append: \.tags, "w")) }
            Self.record(
                "_JSONInsertExpression.json(append: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member._ElementRepresentation>)",
                expected: 26
            ) { Benchmark.consume(inserted.json(append: \.history, entry)) }
            Self.record(
                "_JSONInsertExpression.json(append: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member.Wrapped._Element>)",
                expected: 9
            ) { Benchmark.consume(inserted.json(append: \.extra, "w")) }
            Self.record(
                "_JSONInsertExpression.json(append: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member.Wrapped._ElementRepresentation>)",
                expected: 26
            ) { Benchmark.consume(inserted.json(append: \.drafts, entry)) }
            Self.record("_JSONInsertExpression.json(append: some SQL.Query.Expression<QueryValue._Element>)", expected: 6) {
                Benchmark.consume(words.json(append: "z"))
            }
            Self.record("_JSONInsertExpression.json(append: some SQL.Query.Expression<QueryValue._ElementRepresentation>)", expected: 23) {
                Benchmark.consume(objects.json(append: entry))
            }
            Self.record(
                "_JSONRemoveExpression.json(remove: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>) where Context: _JSONPathMemberContext, Member: SQL::_OptionalProtocol, QueryValue: _JSONRepresentable",
                expected: 6
            ) { Benchmark.consume(removed.json(remove: \.extra)) }
            Self.record(
                "_JSONRemoveExpression.json(remove: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>) where Context: _JSONPathElementContext, QueryValue: _JSONRepresentable",
                expected: 7
            ) { Benchmark.consume(removed.json(remove: \.tags[0])) }
            Self.record(
                "_JSONReplaceExpression.json(replace: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member.Wrapped>)",
                expected: 9
            ) { Benchmark.consume(replaced.json(replace: \.subtitle, "d")) }
            Self.record(
                "_JSONReplaceExpression.json(replace: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member>)",
                expected: 9
            ) { Benchmark.consume(replaced.json(replace: \.tags[0], "w")) }
            Self.record("_JSONSetExpression.json(set:_:)", expected: 12) { Benchmark.consume(set.json(set: \.meta.author, "n")) }
            Self.record("_JSONMutationExpression.fragment", expected: 4) { Benchmark.consume(set.fragment) }
        }

        @Test
        func `a change of a binary document is changed further`() {
            let json = Self.jsonb
            let entry = SQLite.JSON.Representation(output: Meta(author: "q", stars: 1))
            let binary = SQLite.JSONB.Representation(output: Meta(author: "q", stars: 1))
            let inserted = json.jsonb(insert: \.subtitle, "c")
            let words = Self.column(SQLite.JSONB.Representation<[String]>.self).jsonb(append: "y")
            let objects = Self.column(SQLite.JSONB.Representation<[Meta]>.self).jsonb(append: binary)
            let spliced = json.jsonb(splice: \.tags[1], "w")
            let removed = json.jsonb(remove: \.subtitle)
            let replaced = json.jsonb(replace: \.subtitle, "c")
            let set = json.jsonb(set: \.title, "t")
            Self.record("_JSONArrayInsertExpression.jsonb(splice:_:)", expected: 9) { Benchmark.consume(spliced.jsonb(splice: \.tags[1], "v")) }
            Self.record("_JSONInsertExpression.jsonb(insert:_:)", expected: 9) { Benchmark.consume(inserted.jsonb(insert: \.subtitle, "c")) }
            Self.record(
                "_JSONInsertExpression.jsonb(append: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member._Element>)",
                expected: 8
            ) { Benchmark.consume(inserted.jsonb(append: \.tags, "w")) }
            Self.record(
                "_JSONInsertExpression.jsonb(append: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member._ElementRepresentation>)",
                expected: 26
            ) { Benchmark.consume(inserted.jsonb(append: \.history, entry)) }
            Self.record(
                "_JSONInsertExpression.jsonb(append: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member.Wrapped._Element>)",
                expected: 9
            ) { Benchmark.consume(inserted.jsonb(append: \.extra, "w")) }
            Self.record(
                "_JSONInsertExpression.jsonb(append: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member.Wrapped._ElementRepresentation>)",
                expected: 26
            ) { Benchmark.consume(inserted.jsonb(append: \.drafts, entry)) }
            Self.record("_JSONInsertExpression.jsonb(append: some SQL.Query.Expression<QueryValue._Element>)", expected: 6) {
                Benchmark.consume(words.jsonb(append: "z"))
            }
            Self.record("_JSONInsertExpression.jsonb(append: some SQL.Query.Expression<QueryValue._ElementRepresentation>)", expected: 22) {
                Benchmark.consume(objects.jsonb(append: binary))
            }
            Self.record(
                "_JSONRemoveExpression.jsonb(remove: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>) where Context: _JSONPathMemberContext, Member: SQL::_OptionalProtocol, QueryValue: _JSONBRepresentable",
                expected: 6
            ) { Benchmark.consume(removed.jsonb(remove: \.extra)) }
            Self.record(
                "_JSONRemoveExpression.jsonb(remove: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>) where Context: _JSONPathElementContext, QueryValue: _JSONBRepresentable",
                expected: 7
            ) { Benchmark.consume(removed.jsonb(remove: \.tags[0])) }
            Self.record(
                "_JSONReplaceExpression.jsonb(replace: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member.Wrapped>)",
                expected: 9
            ) { Benchmark.consume(replaced.jsonb(replace: \.subtitle, "d")) }
            Self.record(
                "_JSONReplaceExpression.jsonb(replace: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>, _: some SQL.Query.Expression<Member>)",
                expected: 9
            ) { Benchmark.consume(replaced.jsonb(replace: \.tags[0], "w")) }
            Self.record("_JSONSetExpression.jsonb(set:_:)", expected: 12) { Benchmark.consume(set.jsonb(set: \.meta.author, "n")) }
        }

        @Test
        func `an array is counted`() {
            let json = Self.json
            let room = Self.room
            let list = Self.column(SQLite.JSON.Representation<[String]>.self)
            Self.record("SQL.Query.Expression.json(count: SQLite.JSON.Root)", expected: 3) { Benchmark.consume(list.json(count: .root)) }
            Self.record(
                "SQL.Query.Expression.json(count: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>) where Member: _JSONArrayRepresentation, QueryValue: _AnyJSONRepresentable",
                expected: 7
            ) { Benchmark.consume(json.json(count: \.tags)) }
            Self.record(
                "SQL.Query.Expression.json(count: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>) where Context: _OptionalJSONPathContext, Member: _JSONArrayRepresentation, QueryValue: _AnyJSONRepresentable",
                expected: 12
            ) { Benchmark.consume(room.json(count: \.shelf.books)) }
            Self.record(
                "SQL.Query.Expression.json(count: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>) where Member.Wrapped: _JSONArrayRepresentation, Member: SQL::_OptionalProtocol, QueryValue: _AnyJSONRepresentable",
                expected: 7
            ) { Benchmark.consume(json.json(count: \.extra)) }
        }

        @Test
        func `documents are gathered into an array`() {
            let id = Self.column(Int.self)
            let body = Self.column(SQLite.JSON.Representation<Meta>.self)
            let blob = Self.column(SQLite.JSONB.Representation<Meta>.self)
            let optional = Self.column(SQLite.JSON.Representation<Meta>?.self)
            let optionalBlob = Self.column(SQLite.JSONB.Representation<Meta>?.self)
            Self.record(
                "SQL.Query.Expression.json(group: SQLite.Duplicates, filter: (some SQL.Query.Expression<Bool>)?) where QueryValue: _AnyJSONRepresentable",
                expected: 4
            ) { Benchmark.consume(body.json(group: .kept)) }
            Self.record(
                "SQL.Query.Expression.json(group: SQLite.Duplicates, order: some SQL.Query.Expression, filter: (some SQL.Query.Expression<Bool>)?) where QueryValue: _AnyJSONRepresentable",
                expected: 4
            ) { Benchmark.consume(body.json(group: .kept, order: id)) }
            Self.record(
                "SQL.Query.Expression.jsonb(group: SQLite.Duplicates, filter: (some SQL.Query.Expression<Bool>)?) where QueryValue: _AnyJSONRepresentable",
                expected: 4
            ) { Benchmark.consume(blob.jsonb(group: .kept)) }
            Self.record(
                "SQL.Query.Expression.jsonb(group: SQLite.Duplicates, order: some SQL.Query.Expression, filter: (some SQL.Query.Expression<Bool>)?) where QueryValue: _AnyJSONRepresentable",
                expected: 4
            ) { Benchmark.consume(blob.jsonb(group: .kept, order: id)) }
            Self.record(
                "SQL.Query.Expression.json(group: SQLite.Duplicates, filter: (some SQL.Query.Expression<Bool>)?) where QueryValue.Wrapped: _AnyJSONRepresentable, QueryValue: SQL::_OptionalProtocol",
                expected: 4
            ) { Benchmark.consume(optional.json(group: .kept)) }
            Self.record(
                "SQL.Query.Expression.json(group: SQLite.Duplicates, order: some SQL.Query.Expression, filter: (some SQL.Query.Expression<Bool>)?) where QueryValue.Wrapped: _AnyJSONRepresentable, QueryValue: SQL::_OptionalProtocol",
                expected: 4
            ) { Benchmark.consume(optional.json(group: .kept, order: id)) }
            Self.record(
                "SQL.Query.Expression.jsonb(group: SQLite.Duplicates, filter: (some SQL.Query.Expression<Bool>)?) where QueryValue.Wrapped: _AnyJSONRepresentable, QueryValue: SQL::_OptionalProtocol",
                expected: 4
            ) { Benchmark.consume(optionalBlob.jsonb(group: .kept)) }
            Self.record(
                "SQL.Query.Expression.jsonb(group: SQLite.Duplicates, order: some SQL.Query.Expression, filter: (some SQL.Query.Expression<Bool>)?) where QueryValue.Wrapped: _AnyJSONRepresentable, QueryValue: SQL::_OptionalProtocol",
                expected: 4
            ) { Benchmark.consume(optionalBlob.jsonb(group: .kept, order: id)) }
        }

        @Test
        func `a row is written as an object`() {
            let columns = Meta.columns
            let stars = Meta.columns.stars
            let optional = Meta?.columns
            Self.record("Optional.Definition.json", expected: 48) { Benchmark.consume(optional.json) }
            Self.record("Optional.Definition.jsonb", expected: 48) { Benchmark.consume(optional.jsonb) }
            Self.record("SQL.Definition.json(group:filter:)", expected: 33) { Benchmark.consume(columns.json(group: .kept)) }
            Self.record("SQL.Definition.json(group:order:filter:)", expected: 36) { Benchmark.consume(columns.json(group: .kept, order: stars)) }
            Self.record("SQL.Definition.jsonb(group:filter:)", expected: 33) { Benchmark.consume(columns.jsonb(group: .kept)) }
            Self.record("SQL.Definition.jsonb(group:order:filter:)", expected: 36) { Benchmark.consume(columns.jsonb(group: .kept, order: stars)) }
            Self.record("SQL.Definition.json", expected: 26) { Benchmark.consume(columns.json) }
            Self.record("SQL.Definition.jsonb", expected: 26) { Benchmark.consume(columns.jsonb) }
        }

        @Test
        func `each gives the elements of a document`() {
            let objects = Self.column(SQLite.JSON.Representation<[Meta]>.self)
            let list = Self.column(SQLite.JSON.Representation<[String]>.self)
            let named = Self.column(SQLite.JSON.Representation<[String: Meta]>.self)
            let map = Self.column(SQLite.JSON.Representation<[String: Int]>.self)
            Self.record(
                "SQL.Query.Expression.json(each: SQLite.JSON.Root) where Element: SQL.Table & Codable, QueryValue._ElementRepresentation: _JSONObjectRepresentation<Element>, QueryValue: _AnyJSONRepresentable & _JSONArrayRepresentation",
                expected: 4
            ) { Benchmark.consume(objects.json(each: .root)) }
            Self.record(
                "SQL.Query.Expression.json(each: SQLite.JSON.Root) where QueryValue._Element: SQL.Query.Representable & SQL.Query.Bindable, QueryValue: _AnyJSONRepresentable & _JSONArrayRepresentation",
                expected: 4
            ) { Benchmark.consume(list.json(each: .root)) }
            Self.record(
                "SQL.Query.Expression.json(each: SQLite.JSON.Root) where Element: SQL.Table & Codable, QueryValue._Key: SQL.Query.Bindable, QueryValue._ValueRepresentation: _JSONObjectRepresentation<Element>, QueryValue: _AnyJSONRepresentable & _JSONDictionaryRepresentation",
                expected: 4
            ) { Benchmark.consume(named.json(each: .root)) }
            Self.record(
                "SQL.Query.Expression.json(each: SQLite.JSON.Root) where QueryValue._Key: SQL.Query.Bindable, QueryValue._Value: SQL.Query.Representable & SQL.Query.Bindable, QueryValue: _AnyJSONRepresentable & _JSONDictionaryRepresentation",
                expected: 4
            ) { Benchmark.consume(map.json(each: .root)) }
        }

        @Test
        func `each gives the elements of an optional document`() {
            let objects = Self.column(SQLite.JSON.Representation<[Meta]>?.self)
            let list = Self.column(SQLite.JSON.Representation<[String]>?.self)
            let named = Self.column(SQLite.JSON.Representation<[String: Meta]>?.self)
            let map = Self.column(SQLite.JSON.Representation<[String: Int]>?.self)
            Self.record(
                "SQL.Query.Expression.json(each: SQLite.JSON.Root) where Element: SQL.Table & Codable, QueryValue.Wrapped._ElementRepresentation: _JSONObjectRepresentation<Element>, QueryValue.Wrapped: _JSONArrayRepresentation, QueryValue: SQL::_OptionalProtocol",
                expected: 4
            ) { Benchmark.consume(objects.json(each: .root)) }
            Self.record(
                "SQL.Query.Expression.json(each: SQLite.JSON.Root) where QueryValue.Wrapped._Element: SQL.Query.Representable & SQL.Query.Bindable, QueryValue.Wrapped: _JSONArrayRepresentation, QueryValue: SQL::_OptionalProtocol",
                expected: 4
            ) { Benchmark.consume(list.json(each: .root)) }
            Self.record(
                "SQL.Query.Expression.json(each: SQLite.JSON.Root) where Element: SQL.Table & Codable, QueryValue.Wrapped._Key: SQL.Query.Bindable, QueryValue.Wrapped._ValueRepresentation: _JSONObjectRepresentation<Element>, QueryValue.Wrapped: _JSONDictionaryRepresentation, QueryValue: SQL::_OptionalProtocol",
                expected: 4
            ) { Benchmark.consume(named.json(each: .root)) }
            Self.record(
                "SQL.Query.Expression.json(each: SQLite.JSON.Root) where QueryValue.Wrapped._Key: SQL.Query.Bindable, QueryValue.Wrapped._Value: SQL.Query.Representable & SQL.Query.Bindable, QueryValue.Wrapped: _JSONDictionaryRepresentation, QueryValue: SQL::_OptionalProtocol",
                expected: 4
            ) { Benchmark.consume(map.json(each: .root)) }
        }

        @Test
        func `each gives the elements at a path`() {
            let json = Self.json
            Self.record(
                "SQL.Query.Expression.json(each: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>) where Element: SQL.Table & Codable, Member._ElementRepresentation: _JSONObjectRepresentation<Element>, Member: _JSONArrayRepresentation, QueryValue: _AnyJSONRepresentable",
                expected: 7
            ) { Benchmark.consume(json.json(each: \.history)) }
            Self.record(
                "SQL.Query.Expression.json(each: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>) where Member._Element: SQL.Query.Representable & SQL.Query.Bindable, Member: _JSONArrayRepresentation, QueryValue: _AnyJSONRepresentable",
                expected: 7
            ) { Benchmark.consume(json.json(each: \.tags)) }
            Self.record(
                "SQL.Query.Expression.json(each: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>) where Element: SQL.Table & Codable, Member._Key: SQL.Query.Bindable, Member._ValueRepresentation: _JSONObjectRepresentation<Element>, Member: _JSONDictionaryRepresentation, QueryValue: _AnyJSONRepresentable",
                expected: 7
            ) { Benchmark.consume(json.json(each: \.named)) }
            Self.record(
                "SQL.Query.Expression.json(each: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>) where Member._Key: SQL.Query.Bindable, Member._Value: SQL.Query.Representable & SQL.Query.Bindable, Member: _JSONDictionaryRepresentation, QueryValue: _AnyJSONRepresentable",
                expected: 7
            ) { Benchmark.consume(json.json(each: \.counts)) }
        }

        @Test
        func `each gives the elements of a binary document`() {
            let objects = Self.column(SQLite.JSONB.Representation<[Meta]>.self)
            let list = Self.column(SQLite.JSONB.Representation<[String]>.self)
            let named = Self.column(SQLite.JSONB.Representation<[String: Meta]>.self)
            let map = Self.column(SQLite.JSONB.Representation<[String: Int]>.self)
            Self.record(
                "SQL.Query.Expression.jsonb(each: SQLite.JSON.Root) where Element: SQL.Table & Codable, QueryValue._ElementRepresentation: _JSONObjectRepresentation<Element>, QueryValue: _AnyJSONRepresentable & _JSONArrayRepresentation",
                expected: 9
            ) { Benchmark.consume(objects.jsonb(each: .root)) }
            Self.record(
                "SQL.Query.Expression.jsonb(each: SQLite.JSON.Root) where QueryValue._Element: SQL.Query.Representable & SQL.Query.Bindable, QueryValue: _AnyJSONRepresentable & _JSONArrayRepresentation",
                expected: 9
            ) { Benchmark.consume(list.jsonb(each: .root)) }
            Self.record(
                "SQL.Query.Expression.jsonb(each: SQLite.JSON.Root) where Element: SQL.Table & Codable, QueryValue._Key: SQL.Query.Bindable, QueryValue._ValueRepresentation: _JSONObjectRepresentation<Element>, QueryValue: _AnyJSONRepresentable & _JSONDictionaryRepresentation",
                expected: 9
            ) { Benchmark.consume(named.jsonb(each: .root)) }
            Self.record(
                "SQL.Query.Expression.jsonb(each: SQLite.JSON.Root) where QueryValue._Key: SQL.Query.Bindable, QueryValue._Value: SQL.Query.Representable & SQL.Query.Bindable, QueryValue: _AnyJSONRepresentable & _JSONDictionaryRepresentation",
                expected: 9
            ) { Benchmark.consume(map.jsonb(each: .root)) }
        }

        @Test
        func `each gives the elements of an optional binary document`() {
            let objects = Self.column(SQLite.JSONB.Representation<[Meta]>?.self)
            let list = Self.column(SQLite.JSONB.Representation<[String]>?.self)
            let named = Self.column(SQLite.JSONB.Representation<[String: Meta]>?.self)
            let map = Self.column(SQLite.JSONB.Representation<[String: Int]>?.self)
            Self.record(
                "SQL.Query.Expression.jsonb(each: SQLite.JSON.Root) where Element: SQL.Table & Codable, QueryValue.Wrapped._ElementRepresentation: _JSONObjectRepresentation<Element>, QueryValue.Wrapped: _JSONArrayRepresentation, QueryValue: SQL::_OptionalProtocol",
                expected: 9
            ) { Benchmark.consume(objects.jsonb(each: .root)) }
            Self.record(
                "SQL.Query.Expression.jsonb(each: SQLite.JSON.Root) where QueryValue.Wrapped._Element: SQL.Query.Representable & SQL.Query.Bindable, QueryValue.Wrapped: _JSONArrayRepresentation, QueryValue: SQL::_OptionalProtocol",
                expected: 9
            ) { Benchmark.consume(list.jsonb(each: .root)) }
            Self.record(
                "SQL.Query.Expression.jsonb(each: SQLite.JSON.Root) where Element: SQL.Table & Codable, QueryValue.Wrapped._Key: SQL.Query.Bindable, QueryValue.Wrapped._ValueRepresentation: _JSONObjectRepresentation<Element>, QueryValue.Wrapped: _JSONDictionaryRepresentation, QueryValue: SQL::_OptionalProtocol",
                expected: 9
            ) { Benchmark.consume(named.jsonb(each: .root)) }
            Self.record(
                "SQL.Query.Expression.jsonb(each: SQLite.JSON.Root) where QueryValue.Wrapped._Key: SQL.Query.Bindable, QueryValue.Wrapped._Value: SQL.Query.Representable & SQL.Query.Bindable, QueryValue.Wrapped: _JSONDictionaryRepresentation, QueryValue: SQL::_OptionalProtocol",
                expected: 9
            ) { Benchmark.consume(map.jsonb(each: .root)) }
        }

        @Test
        func `each gives the elements at a path of a binary document`() {
            let json = Self.jsonb
            Self.record(
                "SQL.Query.Expression.jsonb(each: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>) where Element: SQL.Table & Codable, Member._ElementRepresentation: _JSONObjectRepresentation<Element>, Member: _JSONArrayRepresentation, QueryValue: _AnyJSONRepresentable",
                expected: 13
            ) { Benchmark.consume(json.jsonb(each: \.history)) }
            Self.record(
                "SQL.Query.Expression.jsonb(each: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>) where Member._Element: SQL.Query.Representable & SQL.Query.Bindable, Member: _JSONArrayRepresentation, QueryValue: _AnyJSONRepresentable",
                expected: 13
            ) { Benchmark.consume(json.jsonb(each: \.tags)) }
            Self.record(
                "SQL.Query.Expression.jsonb(each: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>) where Element: SQL.Table & Codable, Member._Key: SQL.Query.Bindable, Member._ValueRepresentation: _JSONObjectRepresentation<Element>, Member: _JSONDictionaryRepresentation, QueryValue: _AnyJSONRepresentable",
                expected: 13
            ) { Benchmark.consume(json.jsonb(each: \.named)) }
            Self.record(
                "SQL.Query.Expression.jsonb(each: KeyPath<SQLite.JSON.Path<_JSONPathRoot, QueryValue>, SQLite.JSON.Path<Context, Member>>) where Member._Key: SQL.Query.Bindable, Member._Value: SQL.Query.Representable & SQL.Query.Bindable, Member: _JSONDictionaryRepresentation, QueryValue: _AnyJSONRepresentable",
                expected: 13
            ) { Benchmark.consume(json.jsonb(each: \.counts)) }
        }

        @Test
        func `a path is written in the statement that reads it`() {
            let json = Self.json
            let binary = Self.jsonb
            let room = Self.room
            Self.record(
                "SQLite.JSON.Path.subscript(dynamicMember: KeyPath<QueryValue._Object.Definition, SQL.Columns.Stored<QueryValue._Object, Member>>) where Context: _JSONPathContext, QueryValue: _JSONObjectRepresentation",
                expected: 7
            ) { Benchmark.consume(json.json(extract: \.tags)) }
            Self.record(
                "SQLite.JSON.Path.subscript(dynamicMember: KeyPath<QueryValue._Object.Definition, SQL.Columns.Stored<QueryValue._Object, Member>>) where Context: _JSONPathContext, Member.QueryOutput: SQL.Query.Bindable, QueryValue: _JSONObjectRepresentation",
                expected: 7
            ) { Benchmark.consume(json.json(extract: \.title)) }
            Self.record(
                "SQLite.JSON.Path.subscript(dynamicMember: KeyPath<QueryValue.Wrapped._Object.Definition, SQL.Columns.Stored<QueryValue.Wrapped._Object, Member>>) where QueryValue.Wrapped: _JSONObjectRepresentation, QueryValue: SQL::_OptionalProtocol",
                expected: 13
            ) { Benchmark.consume(room.json(extract: \.shelf.books)) }
            Self.record(
                "SQLite.JSON.Path.subscript(dynamicMember: KeyPath<QueryValue.Wrapped._Object.Definition, SQL.Columns.Stored<QueryValue.Wrapped._Object, Member>>) where Member.QueryOutput: SQL.Query.Bindable, QueryValue.Wrapped: _JSONObjectRepresentation, QueryValue: SQL::_OptionalProtocol",
                expected: 13
            ) { Benchmark.consume(json.json(extract: \.spare.author)) }
            Self.record(
                "SQLite.JSON.Path.subscript(_: SQLite.JSON.Index) where Context: _JSONPathContext, QueryValue: _JSONArrayRepresentation",
                expected: 10
            ) { Benchmark.consume(json.json(extract: \.history[0])) }
            Self.record(
                "SQLite.JSON.Path.subscript(_: SQLite.JSON.Index) where Context: _JSONPathContext, QueryValue._Element: SQL.Query.Bindable, QueryValue: _JSONArrayRepresentation",
                expected: 9
            ) { Benchmark.consume(json.json(extract: \.tags[0])) }
            Self.record(
                "SQLite.JSON.Path.subscript(_: SQLite.JSON.Index) where QueryValue.Wrapped: _JSONArrayRepresentation, QueryValue: SQL::_OptionalProtocol",
                expected: 9
            ) { Benchmark.consume(json.json(extract: \.drafts[0])) }
            Self.record(
                "SQLite.JSON.Path.subscript(_: SQLite.JSON.Index) where QueryValue.Wrapped._Element: SQL.Query.Bindable, QueryValue.Wrapped: _JSONArrayRepresentation, QueryValue: SQL::_OptionalProtocol",
                expected: 9
            ) { Benchmark.consume(json.json(extract: \.extra[0])) }
            Self.record(
                "SQLite.JSON.Path.subscript(dynamicMember: KeyPath<Object.Definition, SQL.Columns.Group<Object, Member>>) where Context: _JSONPathContext, Member.QueryOutput == Member, Member._Optionalized == Member?, Member: SQL.Table & Codable, Object: SQL.Table & Codable, QueryValue == SQLite.JSON.Representation<Object>",
                expected: 8
            ) { Benchmark.consume(json.json(extract: \.meta)) }
            Self.record(
                "SQLite.JSON.Path.subscript(dynamicMember: KeyPath<Object.Definition, SQL.Columns.Nullable<Object, Member>>) where Context: _JSONPathContext, Member.QueryOutput == Member, Member: SQL.Table & Codable, Object: SQL.Table & Codable, QueryValue == SQLite.JSON.Representation<Object>",
                expected: 8
            ) { Benchmark.consume(json.json(extract: \.spare)) }
            Self.record(
                "SQLite.JSON.Path.subscript(dynamicMember: KeyPath<Object.Definition, SQL.Columns.Group<Object, Member>>) where Context: _JSONPathContext, Member.QueryOutput == Member, Member._Optionalized == Member?, Member: SQL.Table & Codable, Object: SQL.Table & Codable, QueryValue == SQLite.JSONB.Representation<Object>",
                expected: 19
            ) { Benchmark.consume(binary.jsonb(extract: \.meta)) }
            Self.record(
                "SQLite.JSON.Path.subscript(dynamicMember: KeyPath<Object.Definition, SQL.Columns.Nullable<Object, Member>>) where Context: _JSONPathContext, Member.QueryOutput == Member, Member: SQL.Table & Codable, Object: SQL.Table & Codable, QueryValue == SQLite.JSONB.Representation<Object>",
                expected: 19
            ) { Benchmark.consume(binary.jsonb(extract: \.spare)) }
        }

        @Test
        func `a stored document is decoded`() {
            Self.record("SQLite.JSON.Each.init(decoder:)", expected: 0) {
                var cell = Cell()
                Benchmark.consume(Result { () throws(SQL.Query.Decoding.Error) in try SQLite.JSON.Each<Int, Int>(decoder: &cell) })
            }
            // CEILING: The text is copied to bytes, and JSON's Codable decoder boxes its source, itself and its single-value container.
            Self.record("SQLite.JSON.Representation.init(decoder:)", expected: 4) {
                var cell = Cell()
                Benchmark.consume(Result { () throws(SQL.Query.Decoding.Error) in try SQLite.JSON.Representation<Int>(decoder: &cell) })
            }
            Self.record("SQLite.JSONB.Each.init(decoder:)", expected: 0) {
                var cell = Cell()
                Benchmark.consume(Result { () throws(SQL.Query.Decoding.Error) in try SQLite.JSONB.Each<Int, Int>(decoder: &cell) })
            }
            // CEILING: The text is copied to bytes, and JSON's Codable decoder boxes its source, itself and its single-value container.
            Self.record("SQLite.JSONB.Representation.init(decoder:)", expected: 4) {
                var cell = Cell()
                Benchmark.consume(Result { () throws(SQL.Query.Decoding.Error) in try SQLite.JSONB.Representation<Int>(decoder: &cell) })
            }
            Self.record("SQLite.Identifier.Bytes.init(decoder:)", expected: 2) {
                var cell = Cell()
                Benchmark.consume(Result { () throws(SQL.Query.Decoding.Error) in try SQLite.Identifier.Bytes(decoder: &cell) })
            }
            Self.record("SQLite.Identifier.Uppercased.init(decoder:)", expected: 2) {
                var cell = Cell()
                Benchmark.consume(Result { () throws(SQL.Query.Decoding.Error) in try SQLite.Identifier.Uppercased(decoder: &cell) })
            }
            Self.record("SQLite.Instant.Julian.init(decoder:)", expected: 0) {
                var cell = Cell()
                Benchmark.consume(Result { () throws(SQL.Query.Decoding.Error) in try SQLite.Instant.Julian(decoder: &cell) })
            }
            Self.record("SQLite.Instant.Unix.init(decoder:)", expected: 0) {
                var cell = Cell()
                Benchmark.consume(Result { () throws(SQL.Query.Decoding.Error) in try SQLite.Instant.Unix(decoder: &cell) })
            }
        }
    }
#endif
