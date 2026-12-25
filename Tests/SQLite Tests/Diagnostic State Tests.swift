#if SQL
    import ISO_9075_3
    import SQLite
    import SQLite_SQL
    import Testing

    extension ISO.`9075`.`3`.Diagnostic.State {
        @Suite(.timeLimit(.minutes(1))) struct Test {
            @Suite(.timeLimit(.minutes(1))) struct Unit {}
        }
    }

    extension SQLite.Error.Code {
        @Suite(.timeLimit(.minutes(1))) struct Test {
            @Suite(.timeLimit(.minutes(1))) struct Unit {}
        }
    }

    extension ISO.`9075`.`3`.Diagnostic.State.Test.Unit {
        @Test func `a constraint violation is an integrity constraint violation`() {
            #expect(ISO.`9075`.`3`.Diagnostic.State(.constraint) == .integrityConstraintViolation)
        }

        @Test func `an SQL error is a syntax error or access rule violation`() {
            #expect(ISO.`9075`.`3`.Diagnostic.State(.error) == .syntaxErrorOrAccessRuleViolation)
        }

        @Test func `a datatype mismatch is a data exception`() {
            #expect(ISO.`9075`.`3`.Diagnostic.State(.mismatch) == .dataException)
        }

        @Test func `a value too big is string data right truncation`() {
            #expect(ISO.`9075`.`3`.Diagnostic.State(.tooBig) == .stringDataRightTruncation)
        }

        @Test func `a read-only database is a read-only transaction`() {
            #expect(ISO.`9075`.`3`.Diagnostic.State(.readonly) == .readOnlyTransaction)
        }

        @Test func `a busy database is a serialization failure`() {
            #expect(ISO.`9075`.`3`.Diagnostic.State(.busy) == .serializationFailure)
        }

        @Test func `a locked table is a serialization failure`() {
            #expect(ISO.`9075`.`3`.Diagnostic.State(.locked) == .serializationFailure)
        }

        @Test func `an interrupt is a cancelled operation`() {
            #expect(ISO.`9075`.`3`.Diagnostic.State(.interrupt) == .operationCanceled)
        }

        @Test func `a database that cannot be opened is a connection that cannot be established`() {
            #expect(ISO.`9075`.`3`.Diagnostic.State(.cannotOpen) == .unableToEstablishConnection)
        }

        @Test func `a file that is not a database is a connection that cannot be established`() {
            #expect(ISO.`9075`.`3`.Diagnostic.State(.unrecognized) == .unableToEstablishConnection)
        }

        @Test func `any other result code is a general error`() {
            #expect(ISO.`9075`.`3`.Diagnostic.State(.full) == .generalError)
        }

        @Test func `an extended code takes its primary code's state`() {
            #expect(ISO.`9075`.`3`.Diagnostic.State(SQLite.Error(extendedCode: .constraint(.primary)).code) == .integrityConstraintViolation)
        }
    }

    extension SQLite.Error.Code.Test.Unit {
        @Test func `a diagnostic SQLite reported gives back its extended and primary code`() {
            let error = ISO.`9075`.`3`.Error(SQLite.Error(extendedCode: .constraint(.unique), message: "UNIQUE constraint failed"))
            #expect(SQLite.Error.Code(error) == .constraint(.unique))
            #expect(SQLite.Error.Code(error).map(SQLite.Error.Code.init(primary:)) == .constraint)
        }

        @Test func `a diagnostic another engine reported has no SQLite code`() {
            let error = ISO.`9075`.`3`.Error.diagnostic(ISO.`9075`.`3`.Diagnostic(state: .integrityConstraintViolation, message: "duplicate key"))
            #expect(SQLite.Error.Code(error) == nil)
        }

        @Test func `an error that is no diagnostic has no SQLite code`() {
            #expect(SQLite.Error.Code(ISO.`9075`.`3`.Error.execution("no diagnostic")) == nil)
        }

        @Test func `a missing table is SQLITE_ERROR, read as the result code`() async throws {
            let database = try SQLite.Database()
            let error = await #expect(throws: ISO.`9075`.`3`.Error.self) {
                try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    _ = try connection.execute(#"SELECT * FROM "missing""# as ISO.`9075`.`2`.Fragment)
                }
            }
            #expect(error.flatMap(SQLite.Error.Code.init).map(SQLite.Error.Code.init(primary:)) == .error)
            #expect(error?.state == .syntaxErrorOrAccessRuleViolation)
        }
    }
#endif
