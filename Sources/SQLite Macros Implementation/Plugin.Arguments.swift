#if SQL
    import SwiftSyntax
    import SwiftSyntaxMacros

    extension Plugin {
        struct Arguments {
            var name: String
            var isDeterministic = false
            var representation: ExprSyntax?

            init?(
                of node: AttributeSyntax,
                name: String,
                labels: Set<String>,
                in context: some MacroExpansionContext
            ) {
                self.name = name
                guard case .argumentList(let arguments) = node.arguments else { return }
                for argument in arguments {
                    if let label = argument.label, !labels.contains(label.text) {
                        context.refuse(label, "Unexpected argument: \(label.text)")
                        return nil
                    }
                    switch argument.label?.text {
                    case "as":
                        representation = argument.expression

                    case "isDeterministic":
                        guard let literal = argument.expression.as(BooleanLiteralExprSyntax.self)?.literal else {
                            context.refuse(argument.expression, "Argument must be a boolean literal")
                            return nil
                        }
                        isDeterministic = literal.tokenKind == .keyword(.true)

                    default:
                        guard
                            let string = argument.expression.as(StringLiteralExprSyntax.self)?
                                .representedLiteralValue
                        else {
                            context.refuse(argument.expression, "Argument must be a non-empty string literal")
                            return nil
                        }
                        self.name = string
                    }
                }
            }
        }
    }
#endif
