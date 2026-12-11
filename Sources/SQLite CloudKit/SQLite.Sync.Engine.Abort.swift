#if CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            @frozen public enum Abort {
            }
        }

        extension SQLite.Sync.Engine.Abort {
            public static let permission = "org.swift-institute.SQLite.CloudKit.write-permission-error"
            public static let name = "org.swift-institute.SQLite.CloudKit.invalid-record-name-error"
        }
    #endif
#endif
