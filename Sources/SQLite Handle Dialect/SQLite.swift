#if SQL
    public import ISO_9075_2
    public import SQLite_Handle_Error

    extension SQLite: ISO.`9075`.`2`.Dialect {
        public func placeholder(_ position: Ordinal) -> String { "?" }

        public var defaultPrimaryKey: String { "NULL" }

        public var identity: String { "INTEGER" }

        public var unboundedLimit: String { "-1" }

        public var hold: String { "" }

        public var codePointCollation: String { "BINARY" }

        public var jsonBooleanOpen: String { "json(CASE " }

        public var jsonBooleanClose: String { " WHEN 0 THEN 'false' WHEN 1 THEN 'true' END)" }

        public var dayStartOpen: String { "strftime('%Y-%m-%d 00:00:00.000', " }

        public var dayStartClose: String { ")" }

        public var dayAddOpen: String { "strftime('%Y-%m-%d %H:%M:%f', " }

        public var dayAddSeparator: String { ", CAST(" }

        public var dayAddClose: String { " AS TEXT) || ' days')" }
    }
#endif
