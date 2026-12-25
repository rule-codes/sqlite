#if SQL
    public import Order
    public import SQL

    extension SQLite {
        public protocol Collation: SQL.Collation {
            func compare(_ lhs: RawSpan, _ rhs: RawSpan) -> Order.Comparison
        }
    }
#endif
