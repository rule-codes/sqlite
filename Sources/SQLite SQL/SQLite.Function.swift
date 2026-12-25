#if SQL
    import ISO_9075_2
    public import SQL

    extension SQLite {
        public enum Function {}
    }

    @_transparent
    public func _columnWidth<T: SQL.Query.Expression>(_: T.Type) -> Cardinal {
        T._columnWidth
    }

    @_transparent
    public func _requireQueryRepresentable<T: SQL.Query.Representable>(_: T.Type) -> T.Type {
        T.self
    }
#endif
