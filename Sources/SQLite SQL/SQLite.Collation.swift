public import Order
public import SQL

extension SQLite {
    public protocol Collation: SQL.Collation {
        func compare(_ lhs: UnsafeRawBufferPointer, _ rhs: UnsafeRawBufferPointer) -> Order.Comparison
    }
}

extension SQLite {
    @available(*, deprecated, renamed: "Collation")
    public typealias DatabaseCollation = Collation
}
