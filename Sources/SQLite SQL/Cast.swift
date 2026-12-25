#if SQL
    public import Byte
    public import IETF_RFC_9562
    import ISO_9075_2
    public import SQL

    extension SQL.Query.Expression where QueryValue: SQL.Query.Bindable {
        public func cast<Other: SQLite.Affinity.`Protocol`>(
            as _: Other.Type = Other.self
        ) -> some SQL.Query.Expression<Other> {
            Cast(base: self)
        }
    }

    extension SQL.Query.Expression where QueryValue: SQL.Query.Bindable & _OptionalProtocol {
        public func cast<Other: _OptionalPromotable & SQLite.Affinity.`Protocol`>(
            as _: Other.Type = Other.self
        ) -> some SQL.Query.Expression<Other._Optionalized>
        where Other._Optionalized: SQLite.Affinity.`Protocol` {
            Cast(base: self)
        }
    }

    extension SQLite.Affinity.`Protocol` where Self: BinaryInteger {
        public static var affinity: SQLite.Affinity { .integer }
    }

    extension Int: SQLite.Affinity.`Protocol` {}
    extension Int8: SQLite.Affinity.`Protocol` {}
    extension Int16: SQLite.Affinity.`Protocol` {}
    extension Int32: SQLite.Affinity.`Protocol` {}
    extension Int64: SQLite.Affinity.`Protocol` {}

    extension UInt8: SQLite.Affinity.`Protocol` {}
    extension UInt16: SQLite.Affinity.`Protocol` {}
    extension UInt32: SQLite.Affinity.`Protocol` {}

    extension SQLite.Affinity.`Protocol` where Self: FloatingPoint {
        public static var affinity: SQLite.Affinity { .real }
    }

    extension Double: SQLite.Affinity.`Protocol` {}
    extension Float: SQLite.Affinity.`Protocol` {}

    extension Bool: SQLite.Affinity.`Protocol` {
        public static var affinity: SQLite.Affinity { Int.affinity }
    }

    extension String: SQLite.Affinity.`Protocol` {
        public static var affinity: SQLite.Affinity { .text }
    }

    extension IETF.RFC.`9562`.UUID: SQLite.Affinity.`Protocol` {
        public static var affinity: SQLite.Affinity { .text }
    }

    extension [Byte]: SQLite.Affinity.`Protocol` {
        public static var affinity: SQLite.Affinity { .blob }
    }

    extension Optional: SQLite.Affinity.`Protocol` where Wrapped: SQLite.Affinity.`Protocol` {
        public static var affinity: SQLite.Affinity { Wrapped.affinity }
    }

    private struct Cast<QueryValue: SQLite.Affinity.`Protocol`, Base: SQL.Query.Expression>: SQL.Query.Expression {
        let base: Base
    }

    extension Cast {
        var fragment: ISO.`9075`.`2`.Fragment {
            "CAST(\(base.fragment) AS \(QueryValue.affinity.rawValue))"
        }
    }

    extension RawRepresentable where RawValue: SQLite.Affinity.`Protocol` {
        public static var affinity: SQLite.Affinity { RawValue.affinity }
    }

    extension SQLite.JSON.Representation: SQLite.Affinity.`Protocol` {
        public static var affinity: SQLite.Affinity {
            .text
        }
    }

    #if Tagged
        public import Tagged

        extension Tagged: SQLite.Affinity.`Protocol` where Tag: ~Copyable & ~Escapable, Underlying: SQLite.Affinity.`Protocol` {
            public static var affinity: SQLite.Affinity {
                Underlying.affinity
            }
        }
    #endif
#endif
