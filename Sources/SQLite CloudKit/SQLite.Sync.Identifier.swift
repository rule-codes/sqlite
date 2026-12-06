#if CloudKit
    public import IETF_RFC_4122
    public import SQLite_SQL

    extension SQLite.Sync {
        /// A primary key as the text a CloudKit record name spells it with.
        public protocol Identifier {
            var text: String { get }
        }
    }

    extension SQLite.Sync.Identifier where Self: CustomStringConvertible {
        public var text: String { description }
    }

    extension String: SQLite.Sync.Identifier {}

    extension Substring: SQLite.Sync.Identifier {}

    extension IETF.RFC.`4122`.UUID: SQLite.Sync.Identifier {
        public var text: String {
            String(self).lowercased()
        }
    }

#endif
