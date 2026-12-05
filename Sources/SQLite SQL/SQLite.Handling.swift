extension SQLite {
    /// What a schema statement does when the object it names already exists (`CREATE`) or is missing
    /// (`DROP`).
    public enum Handling: Sendable {
        /// The statement fails with an error. This is SQLite's default.
        case rejected

        /// The statement does nothing (`IF NOT EXISTS`, `IF EXISTS`).
        case ignored
    }
}
