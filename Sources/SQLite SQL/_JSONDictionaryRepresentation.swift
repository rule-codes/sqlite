public import SQL

public protocol _JSONDictionaryRepresentation<_Key, _Value> {
    associatedtype _Key: SQL.QueryRepresentable
    associatedtype _Value: Codable
    associatedtype _ValueRepresentation: SQL.QueryRepresentable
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
