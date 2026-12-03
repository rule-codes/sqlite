public import Order
public import SQL

extension SQLite {
    public protocol DatabaseCollation: Collation {
        func compare(_ lhs: UnsafeRawBufferPointer, _ rhs: UnsafeRawBufferPointer) -> Order.Comparison
    }
}
