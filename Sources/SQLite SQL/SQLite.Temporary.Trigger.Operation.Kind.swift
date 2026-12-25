#if SQL
    public import ISO_9075_2

    extension SQLite.Temporary.Trigger.Operation {
        @usableFromInline
        internal enum Kind: Sendable {
            case insert(operations: [ISO.`9075`.`2`.Fragment])
            case update(operations: [ISO.`9075`.`2`.Fragment], columnNames: [String])
            case delete(operations: [ISO.`9075`.`2`.Fragment])
        }
    }
#endif
