#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Testing

    @Table
    private struct Record {
        let id: Int
    }

    @Suite(.timeLimit(.minutes(5))) struct `Pragma Tests` {
        @Suite(.timeLimit(.minutes(5))) struct Unit {}

        @Suite(.timeLimit(.minutes(5))) struct Integration {}
    }

    extension `Pragma Tests`.Unit {
        @Test func `scalar reads render their pragma names`() throws {
            #expect(try SQLite().render(SQLite.Pragma.Foreign.Key.Enforcement.get.query).sql == "PRAGMA foreign_keys")
            #expect(try SQLite().render(SQLite.Pragma.Foreign.Key.Deferral.get.query).sql == "PRAGMA defer_foreign_keys")
            #expect(try SQLite().render(SQLite.Pragma.Journal.Mode.get.query).sql == "PRAGMA journal_mode")
            #expect(try SQLite().render(SQLite.Pragma.Version.User.get.query).sql == "PRAGMA user_version")
        }

        @Test func `checks render their pragma names`() throws {
            #expect(try SQLite().render(SQLite.Pragma.Check.Quick.get.query).sql == "PRAGMA quick_check")
            #expect(try SQLite().render(SQLite.Pragma.Check.Integrity.get.query).sql == "PRAGMA integrity_check")
        }

        @Test func `boolean writes render numeric SQLite booleans`() throws {
            #expect(try SQLite().render(SQLite.Pragma.Foreign.Key.Enforcement.set(.enabled).query).sql == "PRAGMA foreign_keys = 1")
            #expect(try SQLite().render(SQLite.Pragma.Foreign.Key.Enforcement.set(.disabled).query).sql == "PRAGMA foreign_keys = 0")
            #expect(try SQLite().render(SQLite.Pragma.Foreign.Key.Deferral.set(.enabled).query).sql == "PRAGMA defer_foreign_keys = 1")
            #expect(try SQLite().render(SQLite.Pragma.Foreign.Key.Deferral.set(.disabled).query).sql == "PRAGMA defer_foreign_keys = 0")
        }

        @Test func `typed writes render values without bindings`() throws {
            #expect(try SQLite().render(SQLite.Pragma.Journal.Mode.set(.wal).query).sql == "PRAGMA journal_mode = wal")
            #expect(try SQLite().render(SQLite.Pragma.Version.User.set(42).query).sql == "PRAGMA user_version = 42")
        }

        @Test func `table valued pragmas render typed selections`() throws {
            #expect(
                try SQLite().render(SQLite.Pragma.Database.List.select(\.file).query).sql
                    .contains("FROM pragma_database_list()")
            )
            #expect(
                try SQLite().render(SQLite.Pragma.Foreign.Key.Check.select(\.parent).query).sql
                    .contains("FROM pragma_foreign_key_check()")
            )
            #expect(
                try SQLite().render(SQLite.Pragma.Foreign.Key.List<Record>.select(\.delete).query).sql
                    .contains("FROM pragma_foreign_key_list('record')")
            )
            #expect(
                try SQLite().render(SQLite.Pragma.Index.List<Record>.select(\.name).query).sql
                    .contains("FROM pragma_index_list('record')")
            )
            #expect(
                try SQLite().render(SQLite.Pragma.Table.Info<Record>.select(\.name).query).sql
                    .contains("FROM pragma_table_info('record')")
            )
        }
    }

    extension `Pragma Tests`.Integration {
        @Test func `scalar pragmas round trip typed values`() async throws {
            let database = try SQLite.Database()

            try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.`3`.Error) in
                try SQLite.Pragma.Foreign.Key.Enforcement.set(.enabled).execute(connection)
                let foreignKeys = try SQLite.Pragma.Foreign.Key.Enforcement.get.fetch.one(connection)
                #expect(foreignKeys == true)

                try SQLite.Pragma.Foreign.Key.Deferral.set(.enabled).execute(connection)
                let deferred = try SQLite.Pragma.Foreign.Key.Deferral.get.fetch.one(connection)
                #expect(deferred == true)

                let mode = try SQLite.Pragma.Journal.Mode.set(.memory).fetch.one(connection)
                #expect(mode == .memory)
                let journal = try SQLite.Pragma.Journal.Mode.get.fetch.one(connection)
                #expect(journal == .memory)

                try SQLite.Pragma.Version.User.set(42).execute(connection)
                let version = try SQLite.Pragma.Version.User.get.fetch.one(connection)
                #expect(version == 42)
            }
        }

        @Test func `checks report an intact database`() async throws {
            let database = try SQLite.Database()

            let (quick, integrity) = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                (
                    try SQLite.Pragma.Check.Quick.get.fetch.all(connection),
                    try SQLite.Pragma.Check.Integrity.get.fetch.all(connection)
                )
            }
            #expect(quick == ["ok"])
            #expect(integrity == ["ok"])
        }
    }
#endif
