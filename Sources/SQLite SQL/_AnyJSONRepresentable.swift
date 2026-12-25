#if SQL
    public import SQL

    public protocol _AnyJSONRepresentable: SQL.Query.Representable where QueryOutput: Codable {}
#endif
