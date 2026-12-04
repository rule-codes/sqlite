import ISO_9075_Foundation
public import SQL
import Time

extension SQLite.Temporary.Trigger {
    public enum _Old: SQL.AliasName {}
}

extension SQLite.Temporary.Trigger._Old {
    public static var aliasName: String { "old" }
}
