extension SQLite {
    // UNFROZEN: an error can carry more of SQLite's context, such as the offset of the error in the statement.
    public struct Error: Swift.Error, Hashable, Sendable, CustomStringConvertible {
        public let extendedCode: Code

        public let message: String?

        public let statement: String?

        public init(extendedCode: Code, message: String? = nil, statement: String? = nil) {
            self.extendedCode = extendedCode
            self.message = message
            self.statement = statement
        }
    }
}

extension SQLite.Error {
    public var code: Code { Code(primary: extendedCode) }

    public var description: String {
        var description = "SQLite error \(extendedCode)"
        if let message { description += ": \(message)" }
        if let statement { description += " - while executing `\(statement)`" }
        return description
    }
}

extension SQLite.Error {
    package static var closed: SQLite.Error { SQLite.Error(extendedCode: .misuse, message: "Connection is closed") }

    package static var cancelled: SQLite.Error { SQLite.Error(extendedCode: .interrupt, message: "cancelled") }
}
