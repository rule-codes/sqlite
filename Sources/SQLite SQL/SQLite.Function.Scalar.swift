#if SQL
    public import ISO_9075_2
    public import SQL

    extension SQLite.Function {
        public protocol Scalar<Input, Output>: SQLite.Function.`Protocol` {
            func invoke(_ decoder: inout some SQL.Query.Decoder) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value
        }
    }

    extension SQLite.Function.Scalar {
        @_disfavoredOverload
        public func callAsFunction<each T: SQL.Query.Expression>(
            _ input: repeat each T
        ) -> some SQL.Query.Expression<Output>
        where Input == (repeat (each T).QueryValue) {
            $_isSelecting.withValue(false) {
                SQL.Expression<Output>(
                    "\(quote: name)(\([ISO.`9075`.`2`.Fragment](repeat each input).joined(separator: ", ")))"
                )
            }
        }
    }
#endif
