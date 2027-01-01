#if SQL
    import ISO_9075_2
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Table
    private struct Item {
        let id: Int
        var price: Double
    }

    @Suite(.hang) struct `Dialect Tests` {
        @Test func `spells an unbounded limit as -1`() throws {
            #expect(try SQLite().render(Item.offset(10).select(\.id).query).sql.hasSuffix("LIMIT -1 OFFSET ?"))
        }

        @Test func `rounds a real as it is`() throws {
            #expect(try SQLite().render(Item.select { $0.price.round(2) }.query).sql.hasPrefix(#"SELECT round("item"."price", ?)"#))
            #expect(try SQLite().render(Item.select { $0.price.round() }.query).sql.hasPrefix(#"SELECT round("item"."price")"#))
        }

        @Test func `spells an identity as INTEGER, so the primary key is the row id the engine assigns`() throws {
            let fragment: ISO.`9075`.`2`.Fragment = "CREATE TABLE \(quote: "rows") (\(quote: "number") \(ISO.`9075`.`2`.Keyword.identity) PRIMARY KEY)"
            #expect(try SQLite().render(fragment).sql == #"CREATE TABLE "rows" ("number" INTEGER PRIMARY KEY)"#)
        }
    }
#endif
