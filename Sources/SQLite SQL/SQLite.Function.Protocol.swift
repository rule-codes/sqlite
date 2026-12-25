#if SQL
    import ISO_9075_2
    import SQL

    extension SQLite.Function {
        public protocol `Protocol`<Input, Output> {
            associatedtype Input

            associatedtype Output

            var name: String { get }

            var argumentCount: Int? { get }

            var isDeterministic: Bool { get }
        }
    }
#endif
