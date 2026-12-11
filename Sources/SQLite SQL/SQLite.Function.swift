import ISO_9075
public import SQL

extension SQLite {
    @frozen public enum Function {}
}

@_transparent
public func _columnWidth<T: SQL.Query.Expression>(_: T.Type) -> Int {
    T._columnWidth
}

@_transparent
public func _requireQueryRepresentable<T: SQL.Query.Representable>(_: T.Type) -> T.Type {
    T.self
}
