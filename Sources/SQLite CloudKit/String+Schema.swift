#if CloudKit
    #if canImport(CloudKit) && canImport(CryptoKit)
        import Foundation
        import SQLite_SQL

        extension String {
            func quoted() -> String {
                #"""# + replacingOccurrences(of: #"""#, with: #""""#) + #"""#
            }

            func rewriteSchema(
                dropUniqueConstraints: Bool,
                oldPrimaryKey: String?,
                newPrimaryKey: String,
                foreignKeys: [String],
                uuidFunction: String
            ) throws(SQLite.Sync.Migration.Error) -> String {
                var substring = self[...]
                return try substring.rewriteSchema(
                    dropUniqueConstraints: dropUniqueConstraints,
                    oldPrimaryKey: oldPrimaryKey,
                    newPrimaryKey: newPrimaryKey,
                    foreignKeys: foreignKeys,
                    uuidFunction: uuidFunction
                )
            }
        }

    #endif

#endif
