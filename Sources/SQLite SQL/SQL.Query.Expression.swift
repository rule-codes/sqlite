import ISO_9075
import SQL

extension SQL.Query.Expression {
    var argumentFragment: ISO.`9075`.Fragment {
        $_isSelecting.withValue(false) { queryFragment }
    }
}
