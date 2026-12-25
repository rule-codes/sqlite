#if SQL
    import ISO_9075_2
    public import SQL

    extension Optional.Definition where QueryValue: Codable {
        public var json: some SQL.Query.Expression<SQLite.JSON.Representation<Wrapped>?> {
            SQL.Case().when(rowid.isNot(nil), then: Wrapped.columns.json)
        }
    }

    extension Optional.Definition where QueryValue: Codable {
        public var jsonb: some SQL.Query.Expression<SQLite.JSONB.Representation<Wrapped>?> {
            SQL.Case().when(rowid.isNot(nil), then: Wrapped.columns.jsonb)
        }
    }
#endif
