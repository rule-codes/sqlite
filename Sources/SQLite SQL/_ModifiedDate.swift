#if SQL
    public import ISO_9075_2
    public import SQL
    public import Time

    @frozen public struct _ModifiedDate<QueryValue: _SQLiteDateRepresentation>: SQL.Query.Expression, Modified {
        var base: [ISO.`9075`.`2`.Fragment] = ["'now'"]
        var modifier = SQLite.Modifier()
    }

    extension _ModifiedDate {
        var timeValueArguments: [ISO.`9075`.`2`.Fragment] {
            base + modifier.fragments
        }

        public var fragment: ISO.`9075`.`2`.Fragment {
            QueryValue._dateStorage(timeValueArguments)
        }
    }

    extension SQL.Query.Expression where Self == _ModifiedDate<Time.Instant> {
        public static var now: Self { Self() }
    }

    extension SQL.Query.Expression where Self == _ModifiedDate<SQLite.Instant.Unix> {
        public static var now: Self { Self() }
    }

    extension SQL.Query.Expression where Self == _ModifiedDate<SQLite.Instant.Julian> {
        public static var now: Self { Self() }
    }
#endif
