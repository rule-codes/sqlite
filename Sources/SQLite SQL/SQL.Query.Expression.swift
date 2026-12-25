#if SQL
    import ISO_9075_2
    import SQL

    extension SQL.Query.Expression {
        var argumentFragment: ISO.`9075`.`2`.Fragment {
            $_isSelecting.withValue(false) { fragment }
        }
    }
#endif
