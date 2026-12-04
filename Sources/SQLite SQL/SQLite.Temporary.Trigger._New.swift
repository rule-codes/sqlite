import ISO_9075_Foundation
public import SQL
import Time

extension SQLite.Temporary.Trigger {
    public enum _New: SQL.AliasName {}
}

extension SQLite.Temporary.Trigger._New {
    public static var aliasName: String { "new" }
}
