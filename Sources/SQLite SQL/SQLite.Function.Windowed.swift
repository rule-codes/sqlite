#if SQL
    public import ISO_9075_2
    public import SQL

    extension SQLite.Function {
        public struct Windowed<Base: SQLite.Function.Aggregate>: SQLite.Function.Window {
            public let base: Base

            public init(_ base: Base) {
                self.base = base
            }
        }
    }

    extension SQLite.Function.Windowed {
        public typealias Input = Base.Input

        public typealias Output = Base.Output

        public typealias Element = Base.Element

        public var name: String { base.name }

        public var argumentCount: Int? { base.argumentCount }

        public var isDeterministic: Bool { base.isDeterministic }

        public var initial: ArraySlice<Base.Element> { [] }

        public func step(_ decoder: inout some SQL.Query.Decoder) throws(ISO.`9075`.`2`.Value.Failure) -> Base.Element {
            try base.step(&decoder)
        }

        public func add(_ element: Base.Element, to state: inout ArraySlice<Base.Element>) {
            state.append(element)
        }

        @inlinable
        public func remove(
            _ element: Base.Element,
            from state: inout ArraySlice<Base.Element>
        ) throws(ISO.`9075`.`2`.Value.Failure) {
            guard !state.isEmpty else {
                throw ISO.`9075`.`2`.Value.Failure("An element left a window that holds none")
            }
            state.removeFirst()
        }

        public func value(of state: ArraySlice<Base.Element>) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
            try base.invoke(state)
        }
    }

    extension SQLite.Function.Aggregate {
        public var windowed: SQLite.Function.Windowed<Self> {
            SQLite.Function.Windowed(self)
        }
    }

    extension SQLite.Function.Windowed: Swift.Sendable where Base: Swift.Sendable {}
    extension SQLite.Function.Windowed: Swift.Equatable where Base: Swift.Equatable {}
    extension SQLite.Function.Windowed: Swift.Hashable where Base: Swift.Hashable {}
#endif
