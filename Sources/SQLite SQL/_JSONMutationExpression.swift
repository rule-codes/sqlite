#if SQL
    import ISO_9075_2
    public import SQL

    protocol _JSONMutationExpression: SQL.Query.Expression
    where QueryValue: SQL.Query.Representable {
        var function: ISO.`9075`.`2`.Fragment { get }
        var base: ISO.`9075`.`2`.Fragment { get }
        var arguments: [ISO.`9075`.`2`.Fragment] { get }
        init(function: ISO.`9075`.`2`.Fragment, base: ISO.`9075`.`2`.Fragment, arguments: [ISO.`9075`.`2`.Fragment])
    }

    extension _JSONMutationExpression {
        public var fragment: ISO.`9075`.`2`.Fragment {
            let fragment: ISO.`9075`.`2`.Fragment =
                "\(function)(\(base), \(arguments.joined(separator: ", ")))"
            return _isSelecting ? QueryValue.fragment(decoding: fragment) : fragment
        }

        func appending(_ argument: ISO.`9075`.`2`.Fragment) -> Self {
            Self(function: function, base: base, arguments: arguments + [argument])
        }
    }
#endif
