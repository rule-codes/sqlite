import ISO_9075_Foundation
public import SQL

extension Optional.TableColumns where QueryValue: Codable {
    /// The row as a JSON object, or `NULL` when there is no row.
    public var json: some SQL.Query.Expression<SQLite.JSON.Representation<Wrapped>?> {
        SQL.Case().when(rowid.isNot(nil), then: Wrapped.columns.json)
    }
}

extension Optional.TableColumns where QueryValue: Codable {
    /// The row as a JSONB object, or `NULL` when there is no row.
    public var jsonb: some SQL.Query.Expression<SQLite.JSONB.Representation<Wrapped>?> {
        SQL.Case().when(rowid.isNot(nil), then: Wrapped.columns.jsonb)
    }
}
