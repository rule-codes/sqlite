public import ISO_9075

@frozen public struct SQLite: ISO.`9075`.Dialect {
    public init() {}
}

extension SQLite {
    public func placeholder(_ position: Ordinal) -> String { "?" }

    public var defaultPrimaryKey: String { "NULL" }

    public var identity: String { "INTEGER" }

    public var unboundedLimit: String { "-1" }

    // swift-linter:disable:next compound identifier
    // REASON: witness of ISO.`9075`.Dialect.jsonBooleanOpen, a requirement iso-9075 names.
    public var jsonBooleanOpen: String { "json(CASE " }

    // swift-linter:disable:next compound identifier
    // REASON: witness of ISO.`9075`.Dialect.jsonBooleanClose, a requirement iso-9075 names.
    public var jsonBooleanClose: String { " WHEN 0 THEN 'false' WHEN 1 THEN 'true' END)" }
}
