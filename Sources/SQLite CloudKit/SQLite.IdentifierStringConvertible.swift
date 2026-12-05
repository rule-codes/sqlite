#if CloudKit
    public import IETF_RFC_4122
    public import SQLite_SQL

    extension SQLite {
        public protocol IdentifierStringConvertible {
            init?(rawIdentifier: String)
            var rawIdentifier: String { get }
        }
    }

    extension SQLite.IdentifierStringConvertible where Self: CustomStringConvertible {
        public var rawIdentifier: String { description }
    }

    extension SQLite.IdentifierStringConvertible where Self: LosslessStringConvertible {
        public init?(rawIdentifier: String) {
            self.init(rawIdentifier)
        }
    }

    extension String: SQLite.IdentifierStringConvertible {}

    extension Substring: SQLite.IdentifierStringConvertible {}

    extension IETF.RFC.`4122`.UUID: SQLite.IdentifierStringConvertible {
        public init?(rawIdentifier: String) {
            try? self.init(rawIdentifier)
        }
        public var rawIdentifier: String {
            String(self).lowercased()
        }
    }

#endif
