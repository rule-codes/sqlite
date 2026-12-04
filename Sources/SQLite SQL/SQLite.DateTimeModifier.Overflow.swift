public import ISO_9075_Foundation
public import SQL
public import Time

extension SQLite.DateTimeModifier {
    public enum Overflow: Sendable {
        case ceiling

        case floor
    }
}

extension SQLite.DateTimeModifier.Overflow {
    var fragment: ISO.`9075`.Fragment {
        switch self {
        case .ceiling: "'ceiling'"
        case .floor: "'floor'"
        }
    }
}
