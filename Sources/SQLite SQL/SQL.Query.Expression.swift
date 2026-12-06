import ISO_9075
import SQL

extension SQL.Query.Expression {
    /// The expression's SQL as a function argument, never in its selected form.
    var argumentFragment: ISO.`9075`.Fragment {
        $_isSelecting.withValue(false) { queryFragment }
    }
}
