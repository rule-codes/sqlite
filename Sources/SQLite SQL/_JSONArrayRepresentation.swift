#if SQL
    public import SQL

    public protocol _JSONArrayRepresentation<_Element, _ElementRepresentation> {
        associatedtype _Element: Codable
        associatedtype _ElementRepresentation: SQL.Query.Representable
    }

    extension SQLite.JSON.Representation: _JSONArrayRepresentation
    where QueryOutput: RangeReplaceableCollection, QueryOutput.Element: Codable {
        public typealias _Element = QueryOutput.Element
        public typealias _ElementRepresentation = SQLite.JSON.Representation<QueryOutput.Element>
    }

    extension SQLite.JSONB.Representation: _JSONArrayRepresentation
    where QueryOutput: RangeReplaceableCollection, QueryOutput.Element: Codable {
        public typealias _Element = QueryOutput.Element
        public typealias _ElementRepresentation = SQLite.JSONB.Representation<QueryOutput.Element>
    }
#endif
