import ISO_9075_Foundation
public import SQL

protocol _JSONMutationExpression: SQL.Query.Expression
where QueryValue: SQL.Query.Representable {
    var function: ISO.`9075`.Fragment { get }
    var base: ISO.`9075`.Fragment { get }
    var arguments: [ISO.`9075`.Fragment] { get }
    init(function: ISO.`9075`.Fragment, base: ISO.`9075`.Fragment, arguments: [ISO.`9075`.Fragment])
}

extension _JSONMutationExpression {
    public var queryFragment: ISO.`9075`.Fragment {
        let fragment: ISO.`9075`.Fragment =
            "\(function)(\(base), \(arguments.joined(separator: ", ")))"
        return _isSelecting ? QueryValue.queryFragment(decoding: fragment) : fragment
    }

    func appending(_ argument: ISO.`9075`.Fragment) -> Self {
        Self(function: function, base: base, arguments: arguments + [argument])
    }
}
