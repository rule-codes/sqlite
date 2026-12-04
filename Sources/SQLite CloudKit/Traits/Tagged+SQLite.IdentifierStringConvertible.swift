#if Tagged && CloudKit
    public import SQLite_SQL
    public import Tagged

    extension Tagged: SQLite.IdentifierStringConvertible
    where Tag: ~Copyable & ~Escapable, Underlying: SQLite.IdentifierStringConvertible {
        public init?(rawIdentifier: String) {
            guard let underlying = Underlying(rawIdentifier: rawIdentifier) else { return nil }
            self.init(_unchecked: underlying)
        }

        public var rawIdentifier: String {
            underlying.rawIdentifier
        }
    }

#endif
