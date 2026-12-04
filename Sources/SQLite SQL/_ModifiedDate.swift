public import ISO_9075_Foundation
public import SQL
public import Time

public struct _ModifiedDate<QueryValue: _SQLiteDateRepresentation>: SQL.QueryExpression, Modified {
    var base: [ISO.`9075`.Fragment] = ["'now'"]
    var modifier = SQLite.Modifier()
}

extension _ModifiedDate {
    var timeValueArguments: [ISO.`9075`.Fragment] {
        base + modifier.fragments
    }

    public var queryFragment: ISO.`9075`.Fragment {
        QueryValue._dateStorage(timeValueArguments)
    }
}

extension SQL.QueryExpression where Self == _ModifiedDate<Time.Instant> {
    public static var now: Self { Self() }
}

extension SQL.QueryExpression where Self == _ModifiedDate<SQLite.Instant.Unix> {
    public static var now: Self { Self() }
}

extension SQL.QueryExpression where Self == _ModifiedDate<SQLite.Instant.Julian> {
    public static var now: Self { Self() }
}
