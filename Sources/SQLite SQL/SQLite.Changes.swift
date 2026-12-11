import ISO_9075
public import SQL

extension SQLite {
    @frozen public enum Changes {}
}

extension SQLite.Changes {
    public static var last: some SQL.Statement<Int> {
        SQL.Expression<Int>("SELECT changes()")
    }

    public static var total: some SQL.Statement<Int> {
        SQL.Expression<Int>("SELECT total_changes()")
    }
}
