#if SQL
    import ISO_9075_2
    public import SQL

    extension SQLite.JSON {
        // UNFROZEN: the path keeps its components as text, with caseName beside them; its form is still being designed.
        @dynamicMemberLookup
        public struct Path<Context, QueryValue> {
            var components: [String] = []
            var caseName: String?
        }
    }

    extension SQLite.JSON.Path {
        var pathString: String {
            "$\(components.joined())"
        }

        public subscript<Member>(
            dynamicMember keyPath: KeyPath<
                QueryValue._Object.Definition, SQL.Columns.Stored<QueryValue._Object, Member>
            >
        ) -> SQLite.JSON.Path<Context._Member, Member>
        where Context: _JSONPathContext, QueryValue: _JSONObjectRepresentation {
            SQLite.JSON.Path<Context._Member, Member>(
                components: components + [.member(QueryValue._Object.columns[keyPath: keyPath].name)]
            )
        }

        public subscript<Member>(
            dynamicMember keyPath: KeyPath<
                QueryValue._Object.Definition, SQL.Columns.Stored<QueryValue._Object, Member>
            >
        ) -> SQLite.JSON.Path<Context._Member, Member.QueryOutput>
        where
            Context: _JSONPathContext,
            QueryValue: _JSONObjectRepresentation,
            Member.QueryOutput: SQL.Query.Bindable
        {
            SQLite.JSON.Path<Context._Member, Member.QueryOutput>(
                components: components + [.member(QueryValue._Object.columns[keyPath: keyPath].name)]
            )
        }

        public subscript<Member>(
            dynamicMember keyPath: KeyPath<
                QueryValue.Wrapped._Object.Definition, SQL.Columns.Stored<QueryValue.Wrapped._Object, Member>
            >
        ) -> SQLite.JSON.Path<_JSONPathMember?, Member>
        where
            QueryValue: SQL::_OptionalProtocol,
            QueryValue.Wrapped: _JSONObjectRepresentation
        {
            SQLite.JSON.Path<_JSONPathMember?, Member>(
                components: components + [.member(QueryValue.Wrapped._Object.columns[keyPath: keyPath].name)]
            )
        }

        public subscript<Member>(
            dynamicMember keyPath: KeyPath<
                QueryValue.Wrapped._Object.Definition, SQL.Columns.Stored<QueryValue.Wrapped._Object, Member>
            >
        ) -> SQLite.JSON.Path<_JSONPathMember?, Member.QueryOutput>
        where
            QueryValue: SQL::_OptionalProtocol,
            QueryValue.Wrapped: _JSONObjectRepresentation,
            Member.QueryOutput: SQL.Query.Bindable
        {
            SQLite.JSON.Path<_JSONPathMember?, Member.QueryOutput>(
                components: components + [.member(QueryValue.Wrapped._Object.columns[keyPath: keyPath].name)]
            )
        }

        public subscript(_ index: SQLite.JSON.Index) -> SQLite.JSON.Path<Context._Element, QueryValue._ElementRepresentation>
        where Context: _JSONPathContext, QueryValue: _JSONArrayRepresentation {
            SQLite.JSON.Path<Context._Element, QueryValue._ElementRepresentation>(
                components: components + [index.pathComponent]
            )
        }

        public subscript(_ index: SQLite.JSON.Index) -> SQLite.JSON.Path<Context._Element, QueryValue._Element>
        where
            Context: _JSONPathContext,
            QueryValue: _JSONArrayRepresentation,
            QueryValue._Element: SQL.Query.Bindable
        {
            SQLite.JSON.Path<Context._Element, QueryValue._Element>(components: components + [index.pathComponent])
        }

        public subscript(
            _ index: SQLite.JSON.Index
        ) -> SQLite.JSON.Path<_JSONPathElement?, QueryValue.Wrapped._ElementRepresentation>
        where
            QueryValue: SQL::_OptionalProtocol,
            QueryValue.Wrapped: _JSONArrayRepresentation
        {
            SQLite.JSON.Path<_JSONPathElement?, QueryValue.Wrapped._ElementRepresentation>(
                components: components + [index.pathComponent]
            )
        }

        public subscript(_ index: SQLite.JSON.Index) -> SQLite.JSON.Path<_JSONPathElement?, QueryValue.Wrapped._Element>
        where
            QueryValue: SQL::_OptionalProtocol,
            QueryValue.Wrapped: _JSONArrayRepresentation,
            QueryValue.Wrapped._Element: SQL.Query.Bindable
        {
            SQLite.JSON.Path<_JSONPathElement?, QueryValue.Wrapped._Element>(
                components: components + [index.pathComponent]
            )
        }

        public subscript<Object: SQL.Table & Codable, Member: SQL.Table & Codable>(
            dynamicMember keyPath: KeyPath<Object.Definition, SQL.Columns.Group<Object, Member>>
        ) -> SQLite.JSON.Path<Context._Member, SQLite.JSON.Representation<Member>>
        where
            Context: _JSONPathContext,
            QueryValue == SQLite.JSON.Representation<Object>,
            Member.QueryOutput == Member,
            Member._Optionalized == Member?
        {
            SQLite.JSON.Path<Context._Member, SQLite.JSON.Representation<Member>>(
                components: components + [.member(Object.columns[keyPath: keyPath].field)]
            )
        }

        public subscript<Object: SQL.Table & Codable, Member: SQL.Table & Codable>(
            dynamicMember keyPath: KeyPath<Object.Definition, SQL.Columns.Nullable<Object, Member>>
        ) -> SQLite.JSON.Path<Context._Member, SQLite.JSON.Representation<Member>?>
        where
            Context: _JSONPathContext,
            QueryValue == SQLite.JSON.Representation<Object>,
            Member.QueryOutput == Member
        {
            SQLite.JSON.Path<Context._Member, SQLite.JSON.Representation<Member>?>(
                components: components + [.member(Object.columns[keyPath: keyPath].field)]
            )
        }

        public subscript<Object: SQL.Table & Codable, Member: SQL.Table & Codable>(
            dynamicMember keyPath: KeyPath<Object.Definition, SQL.Columns.Group<Object, Member>>
        ) -> SQLite.JSON.Path<Context._Member, SQLite.JSONB.Representation<Member>>
        where
            Context: _JSONPathContext,
            QueryValue == SQLite.JSONB.Representation<Object>,
            Member.QueryOutput == Member,
            Member._Optionalized == Member?
        {
            SQLite.JSON.Path<Context._Member, SQLite.JSONB.Representation<Member>>(
                components: components + [.member(Object.columns[keyPath: keyPath].field)]
            )
        }

        public subscript<Object: SQL.Table & Codable, Member: SQL.Table & Codable>(
            dynamicMember keyPath: KeyPath<Object.Definition, SQL.Columns.Nullable<Object, Member>>
        ) -> SQLite.JSON.Path<Context._Member, SQLite.JSONB.Representation<Member>?>
        where
            Context: _JSONPathContext,
            QueryValue == SQLite.JSONB.Representation<Object>,
            Member.QueryOutput == Member
        {
            SQLite.JSON.Path<Context._Member, SQLite.JSONB.Representation<Member>?>(
                components: components + [.member(Object.columns[keyPath: keyPath].field)]
            )
        }

        #if CasePaths
            public subscript<Member>(
                dynamicMember keyPath: KeyPath<
                    QueryValue._Object.Definition, SQL.Columns.Case<QueryValue._Object, Member>
                >
            ) -> SQLite.JSON.Path<Context._Case, Member>
            where Context: _JSONPathContext, QueryValue: _JSONObjectRepresentation {
                let name = QueryValue._Object.columns[keyPath: keyPath].name
                return SQLite.JSON.Path<Context._Case, Member>(
                    components: components + [.member(name)],
                    caseName: name
                )
            }

            public subscript<Member>(
                dynamicMember keyPath: KeyPath<
                    QueryValue._Object.Definition, SQL.Columns.Case<QueryValue._Object, Member>
                >
            ) -> SQLite.JSON.Path<Context._Case, Member.QueryOutput>
            where
                Context: _JSONPathContext,
                QueryValue: _JSONObjectRepresentation,
                Member.QueryOutput: SQL.Query.Bindable
            {
                let name = QueryValue._Object.columns[keyPath: keyPath].name
                return SQLite.JSON.Path<Context._Case, Member.QueryOutput>(
                    components: components + [.member(name)],
                    caseName: name
                )
            }

            public subscript<Member>(
                dynamicMember keyPath: KeyPath<
                    QueryValue.Wrapped._Object.Definition, SQL.Columns.Case<QueryValue.Wrapped._Object, Member>
                >
            ) -> SQLite.JSON.Path<_JSONPathCase?, Member>
            where
                QueryValue: SQL::_OptionalProtocol,
                QueryValue.Wrapped: _JSONObjectRepresentation
            {
                let name = QueryValue.Wrapped._Object.columns[keyPath: keyPath].name
                return SQLite.JSON.Path<_JSONPathCase?, Member>(
                    components: components + [.member(name)],
                    caseName: name
                )
            }

            public subscript<Member>(
                dynamicMember keyPath: KeyPath<
                    QueryValue.Wrapped._Object.Definition, SQL.Columns.Case<QueryValue.Wrapped._Object, Member>
                >
            ) -> SQLite.JSON.Path<_JSONPathCase?, Member.QueryOutput>
            where
                QueryValue: SQL::_OptionalProtocol,
                QueryValue.Wrapped: _JSONObjectRepresentation,
                Member.QueryOutput: SQL.Query.Bindable
            {
                let name = QueryValue.Wrapped._Object.columns[keyPath: keyPath].name
                return SQLite.JSON.Path<_JSONPathCase?, Member.QueryOutput>(
                    components: components + [.member(name)],
                    caseName: name
                )
            }

            public subscript<Object: SQL.Table & Codable, Member: SQL.Table & Codable>(
                dynamicMember keyPath: KeyPath<Object.Definition, SQL.Columns.Variant<Object, Member>>
            ) -> SQLite.JSON.Path<Context._Case, SQLite.JSON.Representation<Member>>
            where
                Context: _JSONPathContext,
                QueryValue == SQLite.JSON.Representation<Object>,
                Member.QueryOutput == Member
            {
                let name = Object.columns[keyPath: keyPath].name
                return SQLite.JSON.Path<Context._Case, SQLite.JSON.Representation<Member>>(
                    components: components + [.member(name)],
                    caseName: name
                )
            }

            public subscript<Object: SQL.Table & Codable, Member: SQL.Table & Codable>(
                dynamicMember keyPath: KeyPath<Object.Definition, SQL.Columns.Variant<Object, Member>>
            ) -> SQLite.JSON.Path<Context._Case, SQLite.JSONB.Representation<Member>>
            where
                Context: _JSONPathContext,
                QueryValue == SQLite.JSONB.Representation<Object>,
                Member.QueryOutput == Member
            {
                let name = Object.columns[keyPath: keyPath].name
                return SQLite.JSON.Path<Context._Case, SQLite.JSONB.Representation<Member>>(
                    components: components + [.member(name)],
                    caseName: name
                )
            }
        #endif
    }

    extension String {
        fileprivate static func member(_ name: String) -> String {
            let escaped =
                name
                .replacing("\\", with: "\\\\")
                .replacing("\"", with: "\\\"")
            return ".\"\(escaped)\""
        }
    }
#endif
