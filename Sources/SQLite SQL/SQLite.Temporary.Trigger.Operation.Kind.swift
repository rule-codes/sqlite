public import ISO_9075

extension SQLite.Temporary.Trigger.Operation {
    @usableFromInline
    internal enum Kind: Sendable {
        case insert(operations: [ISO.`9075`.Fragment])
        case update(operations: [ISO.`9075`.Fragment], columnNames: [String])
        case delete(operations: [ISO.`9075`.Fragment])
    }
}
