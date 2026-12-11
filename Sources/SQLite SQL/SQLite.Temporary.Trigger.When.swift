import ISO_9075

extension SQLite.Temporary.Trigger {
    @usableFromInline
    internal enum When: Sendable {
        case before
        case after
        case insteadOf
    }
}

extension SQLite.Temporary.Trigger.When {
    var fragment: ISO.`9075`.Fragment {
        switch self {
        case .before: "BEFORE"
        case .after: "AFTER"
        case .insteadOf: "INSTEAD OF"
        }
    }
}
