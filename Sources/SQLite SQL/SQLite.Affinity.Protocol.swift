public import SQL

extension SQLite.Affinity {
    /// A value whose column has a type affinity, so that an expression can be cast to it.
    public protocol `Protocol`: SQL.Query.Bindable {
        static var affinity: SQLite.Affinity { get }
    }
}
