#if CloudKit
    #if canImport(CloudKit) && canImport(CryptoKit)
        import SQLite
        import SQLite_SQL

        extension SQLite.Pragma.Table.Info {
            var isInt: Bool {
                intTypes.contains(type.uppercased())
            }
            var isText: Bool {
                textTypes.contains(type.uppercased())
            }
        }

        let intTypes: Set<String> = [
            "INT", "INTEGER", "BIGINT",
        ]

        let textTypes: Set<String> = [
            "TEXT", "VARCHAR",
        ]

    #endif

#endif
