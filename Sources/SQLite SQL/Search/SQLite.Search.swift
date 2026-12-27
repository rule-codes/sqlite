#if SQL
    import ISO_9075_2
    public import SQL

    extension SQLite {
        public enum Search {}
    }

    extension SQLite.Search {
        public static func expression(_ column: SQL.Search.Column, _ group: SQL.Search.Query.Group) -> String {
            let words = group.words.map { ISO.`9075`.`2`.Identifier($0).delimited }
            return "{\(column.name)} : (\(words.joined(separator: " OR ")))"
        }
    }
#endif
