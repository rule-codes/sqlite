import ISO_9075
public import SQL

extension Optional.TableColumns where QueryValue: Codable {
    public var json: some SQL.Query.Expression<SQLite.JSON.Representation<Wrapped>?> {
        SQL.Case().when(rowid.isNot(nil), then: Wrapped.columns.json)
    }
}

extension Optional.TableColumns where QueryValue: Codable {
    public var jsonb: some SQL.Query.Expression<SQLite.JSONB.Representation<Wrapped>?> {
        SQL.Case().when(rowid.isNot(nil), then: Wrapped.columns.jsonb)
    }
}
