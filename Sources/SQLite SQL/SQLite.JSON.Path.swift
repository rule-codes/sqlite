#if SQL
    import ISO_9075_2
    public import SQL

    extension SQLite.JSON {
        // UNFROZEN: the path keeps its components as text; its form is still being designed.
        @dynamicMemberLookup
        public struct Path<Context, QueryValue> {
            var components: [String] = []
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
    }

    extension String {
        fileprivate static func member(_ name: String) -> String {
            let isEscaped: (UInt8) -> Bool = { $0 == UInt8(ascii: "\\") || $0 == UInt8(ascii: "\"") }
            guard name.utf8.contains(where: isEscaped) else { return ".\"\(name)\"" }
            var member = Array(".\"".utf8)
            for byte in name.utf8 {
                if isEscaped(byte) { member.append(UInt8(ascii: "\\")) }
                member.append(byte)
            }
            member.append(UInt8(ascii: "\""))
            return String(decoding: member, as: UTF8.self)
        }
    }

    extension SQLite.JSON.Path: Swift.Sendable where Context: Swift.Sendable, QueryValue: Swift.Sendable {}
    extension SQLite.JSON.Path: Swift.Equatable where Context: Swift.Equatable, QueryValue: Swift.Equatable {}
    extension SQLite.JSON.Path: Swift.Hashable where Context: Swift.Hashable, QueryValue: Swift.Hashable {}
#endif
