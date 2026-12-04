public import SQL

extension SQLite.Pragma.Foreign.Key {
    /// Controls enforcement of foreign-key constraints on a database connection.
    public enum Enforcement {}
}

extension SQLite.Pragma.Foreign.Key.Enforcement {
    /// A statement that reads whether foreign-key constraints are enforced.
    public static var get: some SQL.Statement<Bool> {
        SQL.Expression("PRAGMA foreign_keys")
    }

    /// Returns a statement that enables or disables foreign-key constraint enforcement.
    ///
    /// SQLite ignores changes to this setting while a transaction or savepoint is active.
    public static func set(_ setting: SQLite.Pragma.Setting) -> some SQL.Statement<()> {
        SQL.Expression("PRAGMA foreign_keys = \(raw: setting.value)")
    }

    @available(*, deprecated, message: "rewrite: set($0 ? .enabled : .disabled)")
    public static func set(_ enabled: Bool) -> some SQL.Statement<()> {
        set(enabled ? .enabled : .disabled)
    }
}

extension SQLite.Pragma {
    @available(*, deprecated, renamed: "Foreign.Key.Enforcement")
    public typealias ForeignKeys = Foreign.Key.Enforcement
}
