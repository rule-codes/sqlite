#if SQL
    import ISO_9075_2
    import SQL
    import Time

    extension SQLite.Modifier {
        @frozen public enum Overflow: Sendable {
            case ceiling

            case floor
        }
    }

    extension SQLite.Modifier.Overflow {
        var fragment: ISO.`9075`.`2`.Fragment {
            switch self {
            case .ceiling: "'ceiling'"
            case .floor: "'floor'"
            }
        }
    }
#endif
