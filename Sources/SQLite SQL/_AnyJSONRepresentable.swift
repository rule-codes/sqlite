public import SQL

public protocol _AnyJSONRepresentable: SQL.QueryRepresentable where QueryOutput: Codable {}
