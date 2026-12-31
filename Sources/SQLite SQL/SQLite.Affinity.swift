#if SQL
    import Byte
    public import ISO_9075_2
    import SQL

    extension SQLite {
        @frozen public struct Affinity: RawRepresentable {
            public let rawValue: ISO.`9075`.`2`.Fragment

            public init(rawValue: ISO.`9075`.`2`.Fragment) {
                self.rawValue = rawValue
            }
        }
    }

    extension SQLite.Affinity {
        public static let blob = Self(rawValue: "BLOB")
        public static let integer = Self(rawValue: "INTEGER")
        public static let numeric = Self(rawValue: "NUMERIC")
        public static let real = Self(rawValue: "REAL")
        public static let text = Self(rawValue: "TEXT")
    }

    extension SQLite.Affinity: Swift.Equatable {}
    extension SQLite.Affinity: Swift.Hashable {}
#endif
