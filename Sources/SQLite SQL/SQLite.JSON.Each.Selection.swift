#if SQL
    public import ISO_9075_2
    public import SQL

    extension SQLite.JSON.Each {
        @frozen public struct Selection: SQL.Selection {
            public let all: [ISO.`9075`.`2`.Fragment]
        }
    }

    extension SQLite.JSON.Each.Selection {
        public typealias QueryValue = SQLite.JSON.Each<Key, Value>
    }
#endif
