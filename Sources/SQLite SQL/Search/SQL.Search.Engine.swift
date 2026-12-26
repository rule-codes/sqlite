#if SQL
    internal import ISO_9075_2
    public import SQL

    extension SQL.Search.Engine {
        public static var sqlite: Self {
            Self(
                matching: { column, group in
                    "(\(quote: column.table) MATCH \(bind: SQLite.Search.expression(column, group)))"
                },
                requiring: { column, group in
                    "(\(quote: column.table) MATCH \(bind: SQLite.Search.expression(column, group)))"
                },
                ranking: { column, _ in
                    "(-bm25(\(quote: column.table)))"
                },
                highlighting: { column, _, words in
                    """
                    snippet(\(quote: column.table), \
                    (SELECT "cid" FROM pragma_table_info(\(text: column.table)) WHERE "name" = \(text: column.name)), \
                    \(text: String(SQL.Search.Snippet.open)), \(text: String(SQL.Search.Snippet.close)), '', \
                    \(raw: Swift.min(Swift.max(words, 1), 64 as Cardinal)))
                    """
                },
                containing: { text, needle in
                    "(instr(\(text), \(bind: needle)) > 0)"
                },
                locating: { needle, text in
                    "instr(\(text), \(needle))"
                },
                indexing: .sqlite
            )
        }
    }
#endif
