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
    /// Whether the aggregate's argument list starts with `DISTINCT`.
    var isDistinct: Bool { self == .removed }
}
