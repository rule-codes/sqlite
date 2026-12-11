import ISO_9075
public import SQL
import Time

extension SQLite.Temporary.Trigger {
    @frozen public enum _Old: SQL.Alias {}
}

extension SQLite.Temporary.Trigger._Old {
    public static var name: String { "old" }
}
