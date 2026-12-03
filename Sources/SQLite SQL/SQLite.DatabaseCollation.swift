public import Order
public import SQL

extension SQLite {
    public protocol DatabaseCollation: SQL.Collation {
        func compare(_ lhs: UnsafeRawBufferPointer, _ rhs: UnsafeRawBufferPointer) -> Order.Comparison
    }
}
