public import Cardinal
public import Ordinal

extension SQLite.JSON {
    /// An element of a JSON array: at a position counted from the first, or a distance back from the end.
    ///
    /// An integer literal of zero or more is a position, and a negative one a distance back: `0` is the first element
    /// and `-1` the last, as SQLite's JSON paths `$[0]` and `$[#-1]` name them.
    public enum Index: Hashable, Sendable {
        /// The element at `position`, counted from the first, which is at `0`.
        case position(Ordinal)

        /// The element `distance` back from the end: at `1`, the last.
        case back(Cardinal)
    }
}

extension SQLite.JSON.Index: ExpressibleByIntegerLiteral {
    public init(integerLiteral value: Int64) {
        self = value < 0 ? .back(Cardinal(value.magnitude)) : .position(Ordinal(value.magnitude))
    }
}

extension SQLite.JSON.Index {
    /// The index in a JSON path: `[N]` for a position, `[#-N]` for a distance back.
    var pathComponent: String {
        switch self {
        case .position(let position): "[\(position)]"
        case .back(let distance): "[#-\(distance)]"
        }
    }
}
