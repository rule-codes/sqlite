#if SQL
    extension SQLite.Pragma {
        @frozen public enum Setting: Sendable {
            case enabled

            case disabled
        }
    }

    extension SQLite.Pragma.Setting {
        var value: Int {
            switch self {
            case .enabled: 1
            case .disabled: 0
            }
        }
    }
#endif
