public import SQL

extension SQLite.Pragma.Foreign.Key {
    /// Controls whether all foreign-key constraints are deferred until commit.
    public enum Deferral {}
}

extension SQLite.Pragma.Foreign.Key.Deferral {
    /// A statement that reads whether all foreign-key constraints are deferred.
    public static var get: some SQL.Statement<Bool> {
        SQL.Expression("PRAGMA defer_foreign_keys")
    }

    /// Returns a statement that enables or disables deferral of all foreign-key constraints.
    ///
    /// SQLite resets this setting at each commit or rollback.
    public static func set(_ setting: SQLite.Pragma.Setting) -> some SQL.Statement<()> {
        SQL.Expression("PRAGMA defer_foreign_keys = \(raw: setting.value)")
    }

    @available(*, deprecated, message: "rewrite: set($0 ? .enabled : .disabled)")
    public static func set(_ enabled: Bool) -> some SQL.Statement<()> {
        set(enabled ? .enabled : .disabled)
    }
}

extension SQLite.Pragma {
    @available(*, deprecated, renamed: "Foreign.Key.Deferral")
    public typealias DeferForeignKeys = Foreign.Key.Deferral
}
