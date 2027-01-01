#if SQL
    import IETF_RFC_9562
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Standard_Library_Extensions_Test_Support
    import Testing
    import Time

    @DatabaseFunction
    private func negated(_ flag: Bool) -> Bool {
        !flag
    }

    @DatabaseFunction
    private func halved(_ number: Double) -> Double {
        number / 2
    }

    @DatabaseFunction
    private func reversed(_ bytes: [Byte]) -> [Byte] {
        Array(bytes.reversed())
    }

    @DatabaseFunction
    private func successor(_ number: UInt64) -> Int {
        Int(number) + 1
    }

    @DatabaseFunction
    private func seconds(_ instant: Time.Instant) -> Int {
        Int(instant.seconds)
    }

    @DatabaseFunction
    private func identifier(_ uuid: IETF.RFC.`9562`.UUID) -> String {
        String(uuid).uppercased()
    }

    @Suite(.hang) struct `SQLite.Function.Argument Tests` {
        private func answer(_ sql: ISO.`9075`.`2`.Fragment) async throws -> String? {
            var configuration = SQLite.Configuration()
            configuration.prepare { connection throws(ISO.`9075`.`3`.Error) in
                connection.add(function: $negated)
                connection.add(function: $halved)
                connection.add(function: $reversed)
                connection.add(function: $successor)
                connection.add(function: $seconds)
                connection.add(function: $identifier)
            }
            let database = try Scratch.database(configuration: configuration)
            return try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql("SELECT CAST(\(sql) AS TEXT)", as: String?.self).fetch.one(connection).flatMap(\.self)
            }
        }

        @Test func `each argument type is decoded from its storage class`() async throws {
            #expect(try await answer(#""negated"(1)"#) == "0")
            #expect(try await answer(#""negated"(0)"#) == "1")
            #expect(try await answer(#""halved"(3.0)"#) == "1.5")
            #expect(try await answer(#""halved"(3)"#) == "1.5")
            #expect(try await answer(#"hex("reversed"(x'0102'))"#) == "0201")
            #expect(try await answer(#"hex("reversed"(x''))"#)?.isEmpty == true)
            #expect(try await answer(#""successor"(41)"#) == "42")
            #expect(try await answer(#""seconds"('1970-01-01 00:01:00')"#) == "60")
            #expect(
                try await answer(#""identifier"('a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11')"#)
                    == "A0EEBC99-9C0B-4EF8-BB6D-6BB9BD380A11"
            )
        }

        @Test func `an argument of another storage class or an unreadable one fails the call`() async throws {
            for sql: ISO.`9075`.`2`.Fragment in [
                #""negated"('yes')"#,
                #""successor"(-1)"#,
                #""seconds"('no date')"#,
                #""identifier"('no identifier')"#,
                #""halved"('x')"#,
            ] {
                await #expect(throws: (any Swift.Error).self) { try await answer(sql) }
            }
        }

        @Test(
            arguments: [
                (#""negated"(x'00')"#, #"Int64 for argument 0 of \"negated\", found BLOB"#),
                (#""negated"(1.5)"#, #"Int64 for argument 0 of \"negated\", found REAL"#),
                (#""negated"('yes')"#, #"Int64 for argument 0 of \"negated\", found TEXT"#),
                (#""identifier"(1)"#, #"String for argument 0 of \"identifier\", found INTEGER"#),
            ] as [(ISO.`9075`.`2`.Fragment, String)]
        )
        func `an argument of another storage class is named by the class it has`(call: ISO.`9075`.`2`.Fragment, reason: String) async {
            await #expect {
                try await answer(call)
            } throws: {
                "\($0)".contains(reason)
            }
        }
    }

    @DatabaseFunction
    private func nothing() -> [Byte] { [] }

    private struct Document: SQLite.Function.Scalar {
        typealias Input = ()
        typealias Output = String

        let name = "document"
        let argumentCount: Int? = 0
        let isDeterministic = true

        func invoke(_: inout some SQL.Query.Decoder) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
            .json(#"{"a":1}"#.utf8.map(Byte.init(bitPattern:)))
        }
    }

    @Suite(.hang) struct `SQLite.Function.Result Tests` {
        @Test func `a function gives an empty blob as a blob and a document as its text`() async throws {
            var configuration = SQLite.Configuration()
            configuration.prepare { connection throws(ISO.`9075`.`3`.Error) in
                connection.add(function: $nothing)
                connection.add(function: Document())
            }
            let database = try Scratch.database(configuration: configuration)
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                #expect(try #sql(#"SELECT typeof("nothing"()) || length("nothing"())"#, as: String.self).fetch.one(connection) == "blob0")
                #expect(try #sql(#"SELECT "document"()"#, as: String.self).fetch.one(connection) == #"{"a":1}"#)
            }
        }

        @Test func `a bound document is read as JSON`() async throws {
            let value = ISO.`9075`.`2`.Value.json(#"{"a":1}"#.utf8.map(Byte.init(bitPattern:)))
            let database = try Scratch.database()
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                #expect(try #sql("SELECT json_extract(\(ISO.`9075`.`2`.Fragment("\(value)")), '$.a')", as: Int.self).fetch.one(connection) == 1)
            }
        }
    }
#endif
