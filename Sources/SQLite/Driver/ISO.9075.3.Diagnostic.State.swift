#if SQL
    public import ISO_9075_3
    public import SQLite_SQL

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
#endif
