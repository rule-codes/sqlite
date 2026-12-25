#if SQL && Tagged && CloudKit
    public import SQLite_SQL
    public import Tagged

    extension Tagged: SQLite.Sync.Identifier
    where Tag: ~Copyable & ~Escapable, Underlying: SQLite.Sync.Identifier {
        public var text: String {
            underlying.text
        }
    }

#endif
