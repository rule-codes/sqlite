#if SQL
    import Byte
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Testing

    #if Tagged
        import Tagged
    #endif

    private enum Color: String, SQLite.Affinity.`Protocol` {
        case red
    }

    @Suite struct `SQLite.Cast Tests` {
        private func kind(_ expression: some SQL.Query.Expression) async throws -> String? {
            try await kind(of: expression.fragment)
        }

        private func kind(of fragment: ISO.`9075`.`2`.Fragment) async throws -> String? {
            let database = try SQLite.Database()
            return try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql("SELECT typeof(\(fragment))", as: String.self).fetch.one(connection)
            }
        }

        @Test func `a cast gives each type its SQLite affinity`() async throws {
            let digits: SQL.Expression<String> = SQL.Expression("'7'")
            #expect(try await kind(digits.cast(as: Int.self)) == "integer")
            #expect(try await kind(digits.cast(as: Bool.self)) == "integer")
            #expect(try await kind(digits.cast(as: Double.self)) == "real")
            #expect(try await kind(digits.cast(as: String.self)) == "text")
            #expect(try await kind(digits.cast(as: [Byte].self)) == "blob")
            #expect(try await kind(digits.cast(as: Color.self)) == "text")
            #expect(try await kind(digits.cast(as: SQLite.JSON.Representation<[Int]>.self)) == "text")
            #expect(try await kind(digits.cast(as: SQLite.JSONB.Representation<[Int]>.self)) == "blob")
        }

        @Test func `a cast of an optional value stays optional`() async throws {
            let absent: SQL.Expression<String?> = SQL.Expression("NULL")
            let present: SQL.Expression<String?> = SQL.Expression("'7'")
            #expect(try await kind(absent.cast(as: Int.self)) == "null")
            #expect(try await kind(present.cast(as: Int.self)) == "integer")
            #expect(try await kind(present.cast(as: Int?.self)) == "integer")
        }
    }

    #if Tagged
        extension `SQLite.Cast Tests` {
            @Test func `a tagged value has the affinity of its underlying value`() {
                #expect(Tagged<Self, Int>.affinity == Int.affinity)
                #expect(Tagged<Self, String>.affinity == String.affinity)
            }
        }
    #endif
#endif
