#if CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            /// The messages the engine's triggers abort a write with.
            public enum Abort {
            }
        }

        extension SQLite.Sync.Engine.Abort {
            /// A write to a shared record that the user may only read.
            public static let permission = "org.swift-institute.SQLite.CloudKit.write-permission-error"
            /// A record whose primary key CloudKit cannot take as a record name.
            public static let name = "org.swift-institute.SQLite.CloudKit.invalid-record-name-error"
        }
    #endif
#endif
