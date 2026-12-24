public import ISO_9075_3
public import SQLite_SQL
internal import SQLite_Shims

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
    package init(_ error: ISO.`9075`.`3`.Error) {
        switch error {
        case .decoding, .binding: self.init(extendedCode: .mismatch, message: "\(error)")
        case .connection, .execution, .transaction: self.init(extendedCode: .error, message: "\(error)")

        case .diagnostic(let diagnostic):
            self.init(extendedCode: Code(diagnostic) ?? .error, message: diagnostic.message)
        }
    }
}

extension ISO.`9075`.`3`.Error {
    public init(_ error: SQLite.Error) {
        self = .diagnostic(
            ISO.`9075`.`3`.Diagnostic(
                state: ISO.`9075`.`3`.Diagnostic.State(error.code),
                native: error.extendedCode.rawValue,
                message: error.message ?? error.description
            )
        )
    }
}

extension ISO.`9075`.`3`.Diagnostic.State {
    public init(_ code: SQLite.Error.Code) {
        self =
            switch code {
            case .constraint: .integrityConstraintViolation
            case .error: .syntaxErrorOrAccessRuleViolation
            case .mismatch: .dataException
            case .tooBig: .stringDataRightTruncation
            case .readonly: .readOnlyTransaction
            case .busy, .locked: .serializationFailure
            case .interrupt: .operationCanceled
            case .cannotOpen, .unrecognized: .unableToEstablishConnection
            default: .generalError
            }
    }
}

extension SQLite.Error {
    @unsafe
    init(connection: OpaquePointer, statement: String? = nil) {
        self.init(
            extendedCode: Code(rawValue: unsafe sqlite3_extended_errcode(connection)),
            message: unsafe String(cString: sqlite3_errmsg(connection)),
            statement: statement
        )
    }

    init(code: Int32, statement: String? = nil) {
        self.init(
            extendedCode: Code(rawValue: code),
            message: unsafe String(cString: sqlite3_errstr(code)),
            statement: statement
        )
    }

    static var closed: SQLite.Error { SQLite.Error(extendedCode: .misuse, message: "Connection is closed") }

    static var cancelled: SQLite.Error { SQLite.Error(extendedCode: .interrupt, message: "cancelled") }
}
