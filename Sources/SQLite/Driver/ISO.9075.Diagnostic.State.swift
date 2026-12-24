public import ISO_9075_Call_Level_Interface
public import SQLite_SQL

extension ISO.`9075`.Diagnostic.State {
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
