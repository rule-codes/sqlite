#if SQL
    import ISO_9075_2
    public import SQL
    import Time

    public protocol _DateTimeModifiable<QueryValue>: SQL.Query.Expression
    where QueryValue: _SQLiteDateRepresentation {}

    extension SQL.Columns.Stored: _DateTimeModifiable where Value: _SQLiteDateRepresentation {}
    extension SQL.Columns.Generated: _DateTimeModifiable where Value: _SQLiteDateRepresentation {}
    extension SQL.Expression: _DateTimeModifiable where QueryValue: _SQLiteDateRepresentation {}
    extension SQL.Query.Aggregate: _DateTimeModifiable
    where QueryValue: _SQLiteDateRepresentation {}
    extension SQL.Query.Coalesce: _DateTimeModifiable where QueryValue: _SQLiteDateRepresentation {}
    extension _ModifiedDate: _DateTimeModifiable {}

    extension _DateTimeModifiable {
        public func callAsFunction(_ modifier: SQLite.Modifier) -> _ModifiedDate<QueryValue> {
            _ModifiedDate(base: timeValueArguments, modifier: modifier)
        }
    }
#endif
