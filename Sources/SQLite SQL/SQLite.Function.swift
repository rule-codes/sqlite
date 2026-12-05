import ISO_9075_Foundation
public import SQL

extension SQLite {
    /// Functions that a connection registers with SQLite, so that SQL can call them.
    public enum Function {}
}

@_transparent
public func _columnWidth<T: SQL.Query.Expression>(_: T.Type) -> Int {
    T._columnWidth
}

@_transparent
public func _requireQueryRepresentable<T: SQL.Query.Representable>(_: T.Type) -> T.Type {
    T.self
}
