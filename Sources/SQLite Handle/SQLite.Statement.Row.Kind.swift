public import SQLite_Handle_Error

extension SQLite.Statement.Row {
    public enum Kind: Hashable, Sendable {
        case integer
        case real
        case text
        case blob
        case null
    }
}
