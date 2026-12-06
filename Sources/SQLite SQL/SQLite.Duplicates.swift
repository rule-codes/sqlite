import SQL

extension SQLite {
    /// Whether an aggregate function sees each row's value, or each distinct value once (`DISTINCT`).
    public enum Duplicates: Sendable {
        /// Every row's value is aggregated. This is SQL's default.
        case kept

        /// Equal values are aggregated once (`DISTINCT`).
        case removed
    }
}

extension SQLite.Duplicates {
    /// The set quantifier of the aggregate's argument list.
    var quantifier: SQL.Quantifier {
        switch self {
        case .kept: .all
        case .removed: .distinct
        }
    }
}
