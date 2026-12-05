public import SQL

extension SQLite.Affinity {
    /// A value whose column has a type affinity, so that an expression can be cast to it.
    public protocol `Protocol`: SQL.Query.Bindable {
        static var affinity: SQLite.Affinity { get }
    }
}

extension SQLite {
    @available(*, deprecated, renamed: "Affinity.Protocol")
    public typealias ColumnType = Affinity.`Protocol`
}

extension SQLite.Affinity.`Protocol` {
    @available(*, deprecated, renamed: "affinity")
    public static var typeAffinity: SQLite.Affinity { affinity }
}
