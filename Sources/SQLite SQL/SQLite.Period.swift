extension SQLite {
    /// A calendar period that a day is counted within.
    public enum Period: Sendable {
        /// The day of the month, 1 to 31.
        case month

        /// The day of the year, 1 to 366.
        case year
    }
}
