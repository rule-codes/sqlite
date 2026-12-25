#if SQL
    public import ISO_9075_2

    extension SQLite.Function {
        public protocol Window<Input, Output>: SQLite.Function.Aggregate {
            associatedtype State

            var initial: State { get }

            func add(_ element: Element, to state: inout State) throws(ISO.`9075`.`2`.Value.Failure)

            func remove(_ element: Element, from state: inout State) throws(ISO.`9075`.`2`.Value.Failure)

            func value(of state: State) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value
        }
    }

    extension SQLite.Function.Window {
        public func invoke(_ arguments: some Swift.Sequence<Element>) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
            var state = initial
            for element in arguments {
                try add(element, to: &state)
            }
            return try value(of: state)
        }
    }
#endif
