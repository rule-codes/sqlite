public import SQLite_SQL

extension SQLite.Error.Code {
    // UNFROZEN: it names some of SQLite's extended constraint codes; more can be added.
    public enum Constraint: Int32, Hashable, Sendable {
        case check = 1
        case foreign = 3
        case nullability = 5
        case primary = 6
        case unique = 8
    }
}
