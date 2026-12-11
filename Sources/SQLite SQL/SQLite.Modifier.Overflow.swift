import ISO_9075
import SQL
import Time

extension SQLite.Modifier {
    @frozen public enum Overflow: Sendable {
        case ceiling

        case floor
    }
}

extension SQLite.Modifier.Overflow {
    var fragment: ISO.`9075`.Fragment {
        switch self {
        case .ceiling: "'ceiling'"
        case .floor: "'floor'"
        }
    }
}
