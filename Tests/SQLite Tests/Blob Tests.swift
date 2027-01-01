#if SQL
    import Byte
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Table
    private struct Attachment {
        var payload: [Byte] = []
    }

    @Suite(.hang) struct `Blob Tests` {
        let database: SQLite.Database

        init() async throws {
            database = try SQLite.Database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "attachment" ("payload" BLOB NOT NULL)"#).execute(connection)
            }
        }

        @Test func `Byte is laid out exactly like UInt8`() {
            #expect(MemoryLayout<Byte>.size == MemoryLayout<UInt8>.size)
            #expect(MemoryLayout<Byte>.stride == MemoryLayout<UInt8>.stride)
            #expect(MemoryLayout<Byte>.alignment == MemoryLayout<UInt8>.alignment)
        }

        @Test func `a multi-megabyte blob comes back as it was written`() async throws {
            let payload = (0..<(16 << 20)).map { Byte(bitPattern: UInt8(truncatingIfNeeded: $0 &* 31 &+ 7)) }
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try Attachment.insert { Attachment(payload: payload) }.execute(connection)
            }
            let fetched = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try Attachment.all.select(\.payload).fetch.all(connection)
            }
            #expect(fetched == [payload])
        }
    }
#endif
