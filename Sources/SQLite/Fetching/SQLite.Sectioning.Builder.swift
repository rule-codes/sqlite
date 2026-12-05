public import SQL
public import SQLite_SQL

extension SQLite.Sectioning {
    /// Builds a ``SQLite/Sectioning`` from one expression or ordering term.
    @resultBuilder
    public enum Builder {}
}

extension SQLite.Sectioning.Builder {
    public static func buildExpression(_ expression: some SQL.Query.Expression<Key>) -> SQLite.Sectioning<Key> {
        SQLite.Sectioning(expression)
    }

    public static func buildExpression(_ orderingTerm: _OrderingTerm<Key>) -> SQLite.Sectioning<Key> {
        SQLite.Sectioning(orderingTerm)
    }

    public static func buildBlock(_ component: SQLite.Sectioning<Key>) -> SQLite.Sectioning<Key> {
        component
    }

    public static func buildEither(first component: SQLite.Sectioning<Key>) -> SQLite.Sectioning<Key> {
        component
    }

    public static func buildEither(second component: SQLite.Sectioning<Key>) -> SQLite.Sectioning<Key> {
        component
    }
}

extension SQLite {
    @available(*, deprecated, renamed: "SQLite.Sectioning.Builder")
    public typealias SectionBuilder<Key> = SQLite.Sectioning<Key>.Builder
}
