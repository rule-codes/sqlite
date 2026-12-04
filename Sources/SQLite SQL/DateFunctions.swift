public import ISO_9075_Foundation
public import SQL
public import Time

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
    public func callAsFunction(_ modifier: SQLite.DateTimeModifier) -> _ModifiedDate<QueryValue> {
        _ModifiedDate(base: timeValueArguments, modifier: modifier)
    }
}

extension SQL.QueryExpression where QueryValue: _SQLiteDateRepresentation {
    public func strftime(_ format: String) -> some SQL.QueryExpression<String?> {
        SQL.Expression("strftime(\(bind: format), \(timeValueArguments.joined(separator: ", ")))")
    }

    public var year: some SQL.QueryExpression<Int> { component("%Y") }

    public var month: some SQL.QueryExpression<Int> { component("%m") }

    public var day: some SQL.QueryExpression<Int> { component("%d") }

    public var hour: some SQL.QueryExpression<Int> { component("%H") }

    public var minute: some SQL.QueryExpression<Int> { component("%M") }

    public var second: some SQL.QueryExpression<Int> { component("%S") }

    public var fractionalSecond: some SQL.QueryExpression<Double> { component("%f") }

    public var weekday: some SQL.QueryExpression<Int> { component("%w") }

    public var dayOfYear: some SQL.QueryExpression<Int> { component("%j") }

    fileprivate var timeValueArguments: [ISO.`9075`.Fragment] {
        (self as? any TimeValue)?.timeValueArguments
            ?? [queryFragment] + QueryValue._timeValueModifiers
    }
    private func component<T: Numeric & SQLite.ColumnType>(
        _ format: ISO.`9075`.Fragment
    ) -> SQL.Expression<T> {
        SQL.Expression(
            """
            CAST(strftime('\(format)', \(timeValueArguments.joined(separator: ", "))) \
            AS \(T.typeAffinity.rawValue))
            """
        )
    }
}

extension SQL.QueryExpression where Self == _ModifiedDate<Time.Instant> {
    public static var now: Self { Self() }
}

extension SQL.QueryExpression where Self == _ModifiedDate<Time.Instant.UnixTimeRepresentation> {
    public static var now: Self { Self() }
}

extension SQL.QueryExpression where Self == _ModifiedDate<Time.Instant.JulianDayRepresentation> {
    public static var now: Self { Self() }
}

public protocol _SQLiteDateRepresentation: SQL.QueryRepresentable where QueryOutput == Time.Instant {
    static var _timeValueModifiers: [ISO.`9075`.Fragment] { get }
    static func _dateStorage(_ arguments: [ISO.`9075`.Fragment]) -> ISO.`9075`.Fragment
}

private protocol TimeValue {
    var timeValueArguments: [ISO.`9075`.Fragment] { get }
}

public struct _ModifiedDate<QueryValue: _SQLiteDateRepresentation>: SQL.QueryExpression, TimeValue {
    fileprivate var base: [ISO.`9075`.Fragment] = ["'now'"]
    fileprivate var modifier = SQLite.DateTimeModifier()
}

extension _ModifiedDate {
    fileprivate var timeValueArguments: [ISO.`9075`.Fragment] {
        base + modifier.fragments
    }

    public var queryFragment: ISO.`9075`.Fragment {
        QueryValue._dateStorage(timeValueArguments)
    }
}

extension Time.Instant: _SQLiteDateRepresentation {
    public static var _timeValueModifiers: [ISO.`9075`.Fragment] { [] }
    public static func _dateStorage(_ arguments: [ISO.`9075`.Fragment]) -> ISO.`9075`.Fragment {
        subsecDateTime(arguments)
    }
}

func subsecDateTime(_ arguments: [ISO.`9075`.Fragment] = []) -> ISO.`9075`.Fragment {
    return "datetime(\((arguments + ["'subsec'"]).joined(separator: ", ")))"
}

extension Time.Instant.UnixTimeRepresentation: _SQLiteDateRepresentation {
    public static var _timeValueModifiers: [ISO.`9075`.Fragment] { ["'unixepoch'"] }
    public static func _dateStorage(_ arguments: [ISO.`9075`.Fragment]) -> ISO.`9075`.Fragment {
        "unixepoch(\(arguments.joined(separator: ", ")))"
    }
}

extension Time.Instant.JulianDayRepresentation: _SQLiteDateRepresentation {
    public static var _timeValueModifiers: [ISO.`9075`.Fragment] { [] }
    public static func _dateStorage(_ arguments: [ISO.`9075`.Fragment]) -> ISO.`9075`.Fragment {
        "julianday(\(arguments.joined(separator: ", ")))"
    }
}
