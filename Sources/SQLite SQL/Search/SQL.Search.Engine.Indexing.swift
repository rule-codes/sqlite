#if SQL
    internal import ISO_9075_2
    public import SQL

    extension SQL.Search.Engine.Indexing {
        public static var sqlite: Self {
            Self(
                key: "INTEGER PRIMARY KEY",
                collation: "",
                columns: { _ in "" },
                stems: { index in
                    let columns: ISO.`9075`.`2`.Fragment = "\"title\", \"secondary\", \"body\""
                    let added: ISO.`9075`.`2`.Fragment =
                        "INSERT INTO \(quote: index.stems) (\"rowid\", \(columns)) VALUES (new.\"key\", new.\"title\", new.\"secondary\", new.\"body\");"
                    let removed: ISO.`9075`.`2`.Fragment =
                        "INSERT INTO \(quote: index.stems) (\(quote: index.stems), \"rowid\", \(columns)) VALUES ('delete', old.\"key\", old.\"title\", old.\"secondary\", old.\"body\");"
                    return [
                        """
                        CREATE VIRTUAL TABLE \(quote: index.stems) USING fts5(\(columns), content=\(text: index.name), \
                        content_rowid='key', tokenize='porter unicode61')
                        """,
                        "CREATE TRIGGER \(quote: "\(index.name)_added") AFTER INSERT ON \(quote: index.name) BEGIN \(added) END",
                        "CREATE TRIGGER \(quote: "\(index.name)_removed") AFTER DELETE ON \(quote: index.name) BEGIN \(removed) END",
                        "CREATE TRIGGER \(quote: "\(index.name)_changed") AFTER UPDATE ON \(quote: index.name) BEGIN \(removed) \(added) END",
                    ]
                },
                stemmed: { index, field, word in
                    let phrase = "\"" + word.replacing("\"", with: "\"\"") + "\""
                    let match =
                        switch field {
                        case .title: "{title} : \(phrase)"
                        case .secondary: "{secondary} : \(phrase)"
                        case .text: phrase
                        }
                    return "SELECT \"rowid\" AS \"key\" FROM \(quote: index.stems) WHERE \(quote: index.stems) MATCH \(bind: match)"
                }
            )
        }
    }
#endif
