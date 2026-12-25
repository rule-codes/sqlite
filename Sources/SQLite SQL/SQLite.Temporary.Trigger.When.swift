#if SQL
    import ISO_9075_2

    extension SQLite.Temporary.Trigger {
        @usableFromInline
        internal enum When: Sendable {
            case before
            case after
            case insteadOf
        }
    }

    extension SQLite.Temporary.Trigger.When {
        var fragment: ISO.`9075`.`2`.Fragment {
            switch self {
            case .before: "BEFORE"
            case .after: "AFTER"
            case .insteadOf: "INSTEAD OF"
            }
        }
    }
#endif
