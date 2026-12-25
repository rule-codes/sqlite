#if SQL
    extension SQLite.Modifier {
        @frozen public enum Unit: Sendable {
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
#endif
