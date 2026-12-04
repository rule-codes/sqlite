public import ISO_9075_Call_Level_Interface
package import SQL
public import SQLite_SQL

extension SQLite {
    /// What a statement's rows are sectioned by: the section's column, and the order the sections come in.
    public struct Sectioning<Key>: Sendable {
        let select: ISO.`9075`.Fragment
        let order: ISO.`9075`.Fragment

        package init(_ expression: some SQL.QueryExpression) {
            select = expression.queryFragment
            order = expression.queryFragment
        }

        package init<Value>(_ orderingTerm: _OrderingTerm<Value>) {
            select = orderingTerm.baseQueryFragment
            order = orderingTerm.queryFragment
        }
    }
}
