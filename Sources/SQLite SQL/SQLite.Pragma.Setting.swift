extension SQLite.Pragma {
    /// Whether a pragma that switches a behavior on or off has it on.
    public enum Setting: Sendable {
        /// The behavior is on (the pragma's value is 1).
        case enabled

        /// The behavior is off (the pragma's value is 0).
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
