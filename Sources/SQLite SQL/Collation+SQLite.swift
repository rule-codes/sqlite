public import SQL

extension SQL.Collation where Self == SQL.NamedCollation {
    public static var binary: Self { Self("BINARY") }

    public static var nocase: Self { Self("NOCASE") }

    public static var rtrim: Self { Self("RTRIM") }
}
