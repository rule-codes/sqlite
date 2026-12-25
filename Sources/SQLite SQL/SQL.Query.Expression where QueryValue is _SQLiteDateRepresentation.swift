#if SQL
    import ISO_9075_2
    public import SQL
    import Time

    extension SQL.Query.Expression where QueryValue: _SQLiteDateRepresentation {
        public func strftime(_ format: String) -> some SQL.Query.Expression<String?> {
            SQL.Expression("strftime(\(bind: format), \(timeValueArguments.joined(separator: ", ")))")
        }

        public var year: some SQL.Query.Expression<Int> { component("%Y") }

        public var month: some SQL.Query.Expression<Int> { component("%m") }

        public var day: some SQL.Query.Expression<Int> { component("%d") }

        public var hour: some SQL.Query.Expression<Int> { component("%H") }

        public var minute: some SQL.Query.Expression<Int> { component("%M") }

        public var second: some SQL.Query.Expression<Int> { component("%S") }

        public var fractionalSecond: some SQL.Query.Expression<Double> { component("%f") }

        public var weekday: some SQL.Query.Expression<Int> { component("%w") }

        public func day(of period: SQLite.Period) -> some SQL.Query.Expression<Int> {
            let format: ISO.`9075`.`2`.Fragment =
                switch period {
                case .month: "%d"
                case .year: "%j"
                }
            return component(format) as SQL.Expression<Int>
        }

        var timeValueArguments: [ISO.`9075`.`2`.Fragment] {
            (self as? any Modified)?.timeValueArguments
                ?? [fragment] + QueryValue._timeValueModifiers
        }
        private func component<T: Numeric & SQLite.Affinity.`Protocol`>(
            _ format: ISO.`9075`.`2`.Fragment
        ) -> SQL.Expression<T> {
            SQL.Expression(
                """
                CAST(strftime('\(format)', \(timeValueArguments.joined(separator: ", "))) \
                AS \(T.affinity.rawValue))
                """
            )
        }
    }
#endif
