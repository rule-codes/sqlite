#if SQL
    import SQL

    extension SQLite {
        @frozen public enum Duplicates: Sendable {
            case kept

            case removed
        }
    }

    extension SQLite.Duplicates {
        var quantifier: SQL.Quantifier {
            switch self {
            case .kept: .all
            case .removed: .distinct
            }
        }
    }
#endif
