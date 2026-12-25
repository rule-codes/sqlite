#if SQL
    public import SQL

    extension SQLite {
        public enum Search {}
    }

    extension SQLite.Search {
        public static func expression(_ column: SQL.Search.Column, _ group: SQL.Search.Query.Group) -> String {
            let words = group.words.map { "\"" + $0.replacing("\"", with: "\"\"") + "\"" }
            return "{\(column.name)} : (\(words.joined(separator: " OR ")))"
        }
    }
#endif
