extension SQLite.Pragma.Foreign {
    /// Pragmas that inspect foreign-key definitions and violations.
    public enum Key {}
}

extension SQLite.Pragma {
    @available(*, deprecated, renamed: "Foreign.Key")
    public typealias ForeignKey = Foreign.Key
}
