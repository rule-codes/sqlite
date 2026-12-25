#if SQL
    public import ISO_9075_2
    public import SQL

    extension SQLite.Function {
        public protocol Aggregate<Input, Output>: SQLite.Function.`Protocol` {
            associatedtype Element = Input

            func step(_ decoder: inout some SQL.Query.Decoder) throws(ISO.`9075`.`2`.Value.Failure) -> Element

            func invoke(_ arguments: some Swift.Sequence<Element>) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value
        }
    }

    extension SQLite.Function.Aggregate {
        @_disfavoredOverload
        public func callAsFunction(
            _ input: some SQL.Query.Expression<Input>,
            duplicates: SQLite.Duplicates = .kept,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<Output>
        where Input: SQL.Query.Bindable {
            $_isSelecting.withValue(false) {
                SQL.Query.Aggregate<Output>(name, quantifier: duplicates.quantifier, input, filter: filter)
            }
        }

        @_disfavoredOverload
        public func callAsFunction(
            _ input: some SQL.Query.Expression<Input>,
            duplicates: SQLite.Duplicates = .kept,
            order: some SQL.Query.Expression,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<Output>
        where Input: SQL.Query.Bindable {
            $_isSelecting.withValue(false) {
                SQL.Query.Aggregate<Output>(
                    name,
                    quantifier: duplicates.quantifier,
                    input,
                    order: order,
                    filter: filter
                )
            }
        }

        @_disfavoredOverload
        public func callAsFunction<each T: SQL.Query.Expression>(
            _ input: repeat each T,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<Output>
        where Input == (repeat (each T).QueryValue) {
            $_isSelecting.withValue(false) {
                SQL.Query.Aggregate<Output>(name, repeat each input, filter: filter)
            }
        }

        @_disfavoredOverload
        public func callAsFunction<each T: SQL.Query.Expression>(
            _ input: repeat each T,
            order: some SQL.Query.Expression,
            filter: (some SQL.Query.Expression<Bool>)? = Bool?.none
        ) -> some SQL.Query.Expression<Output>
        where Input == (repeat (each T).QueryValue) {
            $_isSelecting.withValue(false) {
                SQL.Query.Aggregate<Output>(name, repeat each input, order: order, filter: filter)
            }
        }
    }
#endif
