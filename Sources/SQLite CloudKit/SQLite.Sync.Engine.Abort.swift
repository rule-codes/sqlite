#if SQL && CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            public enum Abort {
            }
        }

        extension SQLite.Sync.Engine.Abort {
            public static let permission = "codes.rule.SQLite.CloudKit.write-permission-error"
            public static let name = "codes.rule.SQLite.CloudKit.invalid-record-name-error"
        }
    #endif
#endif
