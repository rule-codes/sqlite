import IETF_RFC_4122
import ISO_9075_Call_Level_Interface
import SQL
import SQL_Macros
import SQLite
import SQLite_SQL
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
private func identifier(_ uuid: IETF.RFC.`4122`.UUID) -> String {
    String(uuid).uppercased()
}

@Suite struct `SQLite.Function.Argument Tests` {
    private func answer(_ sql: ISO.`9075`.Fragment) async throws -> String? {
        var configuration = SQLite.Configuration()
        configuration.prepare { connection throws(ISO.`9075`.Error) in
            connection.add(function: $negated)
            connection.add(function: $halved)
            connection.add(function: $reversed)
            connection.add(function: $successor)
            connection.add(function: $seconds)
            connection.add(function: $identifier)
        }
        let database = try Scratch.database(configuration: configuration)
        return try await database.read { connection throws(ISO.`9075`.Error) in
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
        for sql: ISO.`9075`.Fragment in [
            #""negated"('yes')"#,
            #""successor"(-1)"#,
            #""seconds"('no date')"#,
            #""identifier"('no identifier')"#,
            #""halved"('x')"#,
        ] {
            await #expect(throws: (any Swift.Error).self) { try await answer(sql) }
        }
    }
}
