#if SQL
    public import SQL

    public protocol _JSONDictionaryRepresentation<_Key, _Value> {
        associatedtype _Key: SQL.Query.Representable
        associatedtype _Value: Codable
        associatedtype _ValueRepresentation: SQL.Query.Representable
    }

    extension SQLite.JSON.Representation: _JSONDictionaryRepresentation
    where QueryOutput: _DictionaryProtocol, QueryOutput.Key == String, QueryOutput.Value: Codable {
        public typealias _Key = String
        public typealias _Value = QueryOutput.Value
        public typealias _ValueRepresentation = SQLite.JSON.Representation<QueryOutput.Value>
    }

    extension SQLite.JSONB.Representation: _JSONDictionaryRepresentation
    where QueryOutput: _DictionaryProtocol, QueryOutput.Key == String, QueryOutput.Value: Codable {
        public typealias _Key = String
        public typealias _Value = QueryOutput.Value
        public typealias _ValueRepresentation = SQLite.JSONB.Representation<QueryOutput.Value>
    }
#endif
