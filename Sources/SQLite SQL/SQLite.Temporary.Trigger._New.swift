import ISO_9075
public import SQL
import Time

extension SQLite.Temporary.Trigger {
    @frozen public enum _New: SQL.Alias {}
}

extension SQLite.Temporary.Trigger._New {
    public static var name: String { "new" }
}
