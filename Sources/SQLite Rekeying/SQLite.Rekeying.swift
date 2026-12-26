#if SQL
    import Byte
    public import IETF_RFC_9562
    import ISO_9075_2
    import NIST_FIPS_180
    public import SQL
    import SQL_Macros
    public import SQLite
    import SQLite_Rebuild
    public import SQLite_SQL

    extension SQLite {
        public enum Rekeying {}
    }

    extension SQLite.Rekeying {
        public static func run<each T: SQL.Keyed.Table>(
            _ db: borrowing SQLite.Connection,
            primaryKeys tables: repeat (each T).Type,
            uniqueness: Uniqueness = .kept,
            uuid: some SQLite.Function.Scalar<(), IETF.RFC.`9562`.UUID>
        ) throws(SQLite.Rekeying.Error)
        where
            repeat (each T).PrimaryKey: SQLite.Affinity.`Protocol`,
            repeat (each T).Definition.Primary: SQL.Columns.Expression
        {
            let salt = try SQLite.Rekeying.Error.lift { () throws(ISO.`9075`.`3`.Error) in
                try #sql("SELECT \(quote: uuid.name)()", as: IETF.RFC.`9562`.UUID.self).fetch.one(db)
            }
            try run(
                db,
                primaryKeys: repeat each tables,
                uniqueness: uniqueness,
                function: uuid.name,
                salt: String(salt ?? IETF.RFC.`9562`.UUID.random())
            )
        }

        public static func run<each T: SQL.Keyed.Table>(
            _ db: borrowing SQLite.Connection,
            primaryKeys tables: repeat (each T).Type,
            uniqueness: Uniqueness = .kept
        ) throws(SQLite.Rekeying.Error)
        where
            repeat (each T).PrimaryKey: SQLite.Affinity.`Protocol`,
            repeat (each T).Definition.Primary: SQL.Columns.Expression
        {
            try run(
                db,
                primaryKeys: repeat each tables,
                uniqueness: uniqueness,
                function: "uuid",
                salt: String(IETF.RFC.`9562`.UUID.random())
            )
        }

        private static func run<each T: SQL.Keyed.Table>(
            _ db: borrowing SQLite.Connection,
            primaryKeys tables: repeat (each T).Type,
            uniqueness: Uniqueness,
            function: String,
            salt: String
        ) throws(SQLite.Rekeying.Error)
        where
            repeat (each T).PrimaryKey: SQLite.Affinity.`Protocol`,
            repeat (each T).Definition.Primary: SQL.Columns.Expression
        {
            db.add(function: $backfillUUID)
            defer { db.remove(function: $backfillUUID) }

            var migratedTableNames: [String] = []
            for table in repeat each tables {
                migratedTableNames.append(table.primary.name)
            }
            var rebuilds: [SQLite.Rebuild] = []
            for table in repeat each tables {
                rebuilds.append(
                    try table.rebuild(
                        db: db,
                        uniqueness: uniqueness,
                        function: function,
                        migratedTableNames: migratedTableNames,
                        salt: salt
                    )
                )
            }
            try SQLite.Rekeying.Error.lift { () throws(ISO.`9075`.`3`.Error) in
                guard try SQLite.Schema.where({ $0.name.eq("sqlite_sequence") }).fetch.count(db) > 0 else { return }
                for table in migratedTableNames {
                    try #sql("DELETE FROM sqlite_sequence WHERE name = \(bind: table)").execute(db)
                }
            }
            do throws(SQLite.Rebuild.Error) {
                try db.rebuild(rebuilds)
            } catch {
                switch error {
                case .database(let error): throw .database(error)
                default: throw .rebuild(error)
                }
            }

            let checks = try SQLite.Rekeying.Error.lift { () throws(ISO.`9075`.`3`.Error) in try SQLite.Pragma.Foreign.Key.Check.all.fetch.all(db) }
            if !checks.isEmpty {
                throw .foreignKeyViolations(checks)
            }
        }
    }

    @DatabaseFunction("rulecodes_rekeying_backfillUUID")
    func backfillUUID(id: Int, table: String, salt: String) -> IETF.RFC.`9562`.UUID {
        let digest = NIST.FIPS.`180`.SHA256.digest("\(table):\(id):\(salt)".utf8.map(Byte.init(bitPattern:))).bytes.map(\.bitPattern)
        return IETF.RFC.`9562`.UUID(
            bytes: (
                digest[0], digest[1], digest[2], digest[3], digest[4], digest[5], digest[6], digest[7],
                digest[8], digest[9], digest[10], digest[11], digest[12], digest[13], digest[14], digest[15]
            )
        )
    }
#endif
