#if SQL && CloudKit
    public import IETF_RFC_9562
    public import SQLite_SQL

    extension SQLite.Sync {
        public protocol Identifier {
            var text: String { get }
        }
    }

    extension SQLite.Sync.Identifier where Self: CustomStringConvertible {
        public var text: String { description }
    }

    extension String: SQLite.Sync.Identifier {}

    extension Substring: SQLite.Sync.Identifier {}

    extension IETF.RFC.`9562`.UUID: SQLite.Sync.Identifier {
        public var text: String {
            String(self).lowercased()
        }
    }

#endif
