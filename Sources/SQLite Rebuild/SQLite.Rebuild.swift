#if SQL
    public import ISO_9075_2
    public import SQLite_SQL

    extension SQLite {
        public struct Rebuild: Sendable {
            public var table: String

            public var definition: ISO.`9075`.`2`.Fragment

            public var filling: [String: ISO.`9075`.`2`.Fragment]

            public var dropping: [String]

            public init(
                _ table: String,
                as definition: ISO.`9075`.`2`.Fragment,
                filling: [String: ISO.`9075`.`2`.Fragment] = [:],
                dropping: [String] = []
            ) {
                self.table = table
                self.definition = definition
                self.filling = filling
                self.dropping = dropping
            }
        }
    }

    extension SQLite.Rebuild: Swift.Equatable {}
    extension SQLite.Rebuild: Swift.Hashable {}
#endif
