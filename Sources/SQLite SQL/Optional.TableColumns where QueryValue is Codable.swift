import ISO_9075_Foundation
public import SQL

extension Optional.TableColumns where QueryValue: Codable {
    /// The row as a JSON object, or `NULL` when there is no row.
    public var json: some SQL.Query.Expression<SQLite.JSON.Representation<Wrapped>?> {
        SQL.Case().when(rowid.isNot(nil), then: Wrapped.columns.json)
    }

    @available(*, deprecated, renamed: "json")
    public func jsonObject() -> some SQL.QueryExpression<SQLite.JSON.Representation<Wrapped>?> {
        json
    }
}

extension Optional.TableColumns where QueryValue: Codable {
    /// The row as a JSONB object, or `NULL` when there is no row.
    public var jsonb: some SQL.Query.Expression<SQLite.JSONB.Representation<Wrapped>?> {
        SQL.Case().when(rowid.isNot(nil), then: Wrapped.columns.jsonb)
    }

    @available(*, deprecated, renamed: "jsonb")
    public func jsonbObject() -> some SQL.QueryExpression<SQLite.JSONB.Representation<Wrapped>?> {
        jsonb
    }
}
