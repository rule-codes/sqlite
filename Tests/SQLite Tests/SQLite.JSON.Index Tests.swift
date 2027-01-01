#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Standard_Library_Extensions_Test_Support
    import Testing

    extension SQLite.JSON.Index {
        @Suite(.hang) struct Test {
            @Suite struct Integration {}
        }
    }

    extension SQLite.JSON.Index.Test.Integration {
        private func element(
            _ path: KeyPath<
                SQLite.JSON.Path<_JSONPathRoot, SQLite.JSON.Representation<[String]>>,
                SQLite.JSON.Path<_JSONPathElement, String>
            >
        ) async throws -> String? {
            let database = try SQLite.Database()
            let names = #sql(#"'["a","b","c"]'"#, as: SQLite.JSON.Representation<[String]>.self)
            let extracted = #sql("SELECT \(names.json(extract: path))", as: String.self)
            return try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try extracted.fetch.one(connection)
            }
        }

        @Test func `a position counts from the first element, which is at zero`() async throws {
            #expect(try await element(\.[0]) == "a")
            #expect(try await element(\.[2]) == "c")
        }

        @Test func `a negative literal counts back from the end, where one back is the last`() async throws {
            #expect(try await element(\.[-1]) == "c")
            #expect(try await element(\.[-3]) == "a")
            #expect(try await element(\.[SQLite.JSON.Index.back(2)]) == "b")
        }
    }
#endif
