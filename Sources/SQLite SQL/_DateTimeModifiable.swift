import ISO_9075_Foundation
public import SQL
import Time

public protocol _DateTimeModifiable<QueryValue>: SQL.QueryExpression
where QueryValue: _SQLiteDateRepresentation {}

extension SQL.TableColumn: _DateTimeModifiable where Value: _SQLiteDateRepresentation {}
extension SQL.GeneratedColumn: _DateTimeModifiable where Value: _SQLiteDateRepresentation {}
extension SQL.Expression: _DateTimeModifiable where QueryValue: _SQLiteDateRepresentation {}
extension SQL.AggregateFunctionExpression: _DateTimeModifiable
where QueryValue: _SQLiteDateRepresentation {}
extension SQL.CoalesceFunction: _DateTimeModifiable where QueryValue: _SQLiteDateRepresentation {}
extension _ModifiedDate: _DateTimeModifiable {}

extension _DateTimeModifiable {
    public func callAsFunction(_ modifier: SQLite.Modifier) -> _ModifiedDate<QueryValue> {
        _ModifiedDate(base: timeValueArguments, modifier: modifier)
    }
}
