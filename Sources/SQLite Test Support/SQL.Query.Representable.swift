#if SQL
    internal import ISO_9075_2
    public import ISO_9075_3
    public import SQL
    public import SQLite
    public import SQLite_SQL

    extension SQL.Query.Representable {
        public static func rows<each Argument: SQL.Query.Bindable>(
            _ connection: borrowing SQLite.Connection,
            sql: String,
            arguments: repeat each Argument
        ) throws(ISO.`9075`.`3`.Error) -> [QueryOutput] {
            try SQL.Expression<Self>(ISO.`9075`.`2`.Fragment(text: sql, binding: repeat each arguments)).fetch.all(connection)
        }

        public static func row<each Argument: SQL.Query.Bindable>(
            _ connection: borrowing SQLite.Connection,
            sql: String,
            arguments: repeat each Argument
        ) throws(ISO.`9075`.`3`.Error) -> QueryOutput? {
            try SQL.Expression<Self>(ISO.`9075`.`2`.Fragment(text: sql, binding: repeat each arguments)).fetch.one(connection)
        }
    }
#endif
