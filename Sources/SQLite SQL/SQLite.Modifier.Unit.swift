extension SQLite.Modifier {
    /// A calendar unit that a time can be moved back to the start of.
    public enum Unit: Sendable {
        case day

        case month

        case year
    }
}

extension SQLite.Modifier.Unit {
    var name: String {
        switch self {
        case .day: "day"
        case .month: "month"
        case .year: "year"
        }
    }
}
