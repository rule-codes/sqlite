public import ISO_9075_Foundation
public import SQL
public import Time

extension SQLite.TemporaryTrigger {
    public enum _New: SQL.AliasName {}
}

extension SQLite.TemporaryTrigger._New {
    public static var aliasName: String { "new" }
}
