import ISO_9075_Foundation

extension SQLite.Temporary.Trigger {
    enum When: Sendable {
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
