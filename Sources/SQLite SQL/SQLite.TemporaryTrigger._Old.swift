public import ISO_9075_Foundation
public import SQL
public import Time

extension SQLite.TemporaryTrigger {
    public enum _Old: SQL.AliasName {}
}

extension SQLite.TemporaryTrigger._Old {
    public static var aliasName: String { "old" }
}
