extension SQLite.JSON {
    /// The whole JSON value, as the argument of a function that SQLite calls with no path.
    ///
    /// `json(each: .root)` is `json_each(x)`, where `json(each: \.self)` is `json_each(x, '$')`.
    public enum Root: Sendable {
        case root
    }
}
