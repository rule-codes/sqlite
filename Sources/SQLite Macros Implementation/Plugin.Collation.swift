#if SQL
    public import SwiftSyntax
    import SwiftSyntaxBuilder
    public import SwiftSyntaxMacros

    extension Plugin {
        public enum Collation {}
    }

    extension Plugin.Collation: PeerMacro {
        public static func expansion<D: DeclSyntaxProtocol, C: MacroExpansionContext>(
            of node: AttributeSyntax,
            providingPeersOf declaration: D,
            in context: C
        ) throws -> [DeclSyntax] {
            guard let declaration = declaration.as(FunctionDeclSyntax.self) else {
                context.refuse(node, "'@DatabaseCollation' can only be applied to functions")
                return []
            }
            let signature = declaration.signature
            guard
                let result = result(of: signature, in: context),
                isPlain(signature.effectSpecifiers, in: context),
                let (first, second, argument) = operands(of: signature.parameterClause, in: context),
                let arguments = Plugin.Arguments(
                    of: node,
                    name: declaration.name.trimmedDescription.withoutBackticks,
                    labels: [],
                    in: context
                )
            else { return [] }

            let peer = Plugin.Peer(
                declaration.name,
                attributes: declaration.attributes.removing("DatabaseCollation"),
                modifiers: declaration.modifiers,
                in: context
            )
            func labeled(_ lhs: String, _ rhs: String) -> String {
                "\(first.argument(lhs)), \(second.argument(rhs))"
            }

            var texts: [String] = []
            var checked = peer.reference
            if argument.isNonEscapable {
                checked = context.unique("\(peer.name)IsolationProbe")
                texts.append(peer.probe(checked))
            }
            let types = (first.type.trimmedDescription, second.type.trimmedDescription)
            texts.append(
                peer.projection(
                    check: context.check("collation", checked, for: node),
                    capturing: "(\(peer.reference))"
                )
            )
            let lhs = argument.value(of: "lhs")
            let rhs = argument.value(of: "rhs")
            let call: String
            switch peer.owner {
            case .none:
                let thunk = context.unique(peer.name)
                texts.append(
                    peer.thunk(
                        thunk,
                        "(\n_ arg0: \(types.0), _ arg1: \(types.1)\n) -> \(result)",
                        calling: "\(argument == .unsafeRawBufferPointer ? "unsafe " : "")"
                            + "\(peer.reference)(\(labeled("arg0", "arg1")))"
                    )
                )
                call = "\(thunk)(\(lhs), \(rhs))"

            case .instance:
                call = "base.\(peer.reference)(\(labeled(lhs, rhs)))"

            case .scope:
                call = "self.body(\(lhs), \(rhs))"
            }
            let prologue = peer.guarding { "Swift.preconditionFailure(\n\($0)\n)" }
            texts.append(
                peer.witness(
                    "SQLite_SQL::SQLite.Collation",
                    """
                    public var name: Swift.String {
                    \(StringLiteralExprSyntax(content: arguments.name))
                    }
                    \(peer.storage(body: "(\(types.0), \(types.1)) -> \(result)"))
                    public func compare(
                    _ lhs: Swift.RawSpan, _ rhs: Swift.RawSpan
                    ) -> Order::Order.Comparison {
                    lhs.withUnsafeBytes { lhs in
                    rhs.withUnsafeBytes { rhs in
                    \(prologue)\(argument.returning(call))
                    }
                    }
                    }
                    """
                )
            )
            return texts.map(DeclSyntax.init(source:))
        }

        private static func result(
            of signature: FunctionSignatureSyntax,
            in context: some MacroExpansionContext
        ) -> String? {
            let message = "'@DatabaseCollation' functions must return 'Order.Comparison'"
            let order: TypeSyntax = "Order::Order.Comparison"
            guard let type = signature.returnClause?.type else {
                var returning = signature
                returning.parameterClause.trailingTrivia = []
                returning.returnClause = ReturnClauseSyntax(
                    arrow: .arrowToken(leadingTrivia: .space, trailingTrivia: .space),
                    type: order,
                    trailingTrivia: .space
                )
                context.refuse(
                    signature,
                    message,
                    fixIts: [.replacing(signature, with: returning, "Return 'Order.Comparison'")]
                )
                return nil
            }
            let written = type.trimmedDescription
            guard ["Order.Comparison", "Order::Order.Comparison"].contains(written) else {
                context.refuse(
                    type,
                    message,
                    fixIts: [
                        .replacing(
                            type,
                            with: order.with(\.trailingTrivia, type.trailingTrivia),
                            "Replace '\(written)' with 'Order.Comparison'"
                        )
                    ]
                )
                return nil
            }
            return written
        }

        private static func isPlain(
            _ effects: FunctionEffectSpecifiersSyntax?,
            in context: some MacroExpansionContext
        ) -> Bool {
            if let async = effects?.asyncSpecifier {
                context.refuse(
                    async,
                    "'@DatabaseCollation' functions cannot be asynchronous",
                    fixIts: [.replacing(async, with: TokenSyntax(""), "Remove 'async'")]
                )
                return false
            }
            if let throwing = effects?.throwsClause {
                context.refuse(
                    throwing,
                    "'@DatabaseCollation' functions cannot throw",
                    fixIts: [.replacing(throwing, with: TokenSyntax(""), "Remove 'throws'")]
                )
                return false
            }
            return true
        }

        private static func operands(
            of clause: FunctionParameterClauseSyntax,
            in context: some MacroExpansionContext
        ) -> (FunctionParameterSyntax, FunctionParameterSyntax, Argument)? {
            let message =
                "'@DatabaseCollation' functions must take two 'String', two 'UnsafeRawBufferPointer', two"
                + " 'UTF8Span', or two 'Span<UInt8>' arguments"
            let parameters = clause.parameters
            guard parameters.count == 2, let first = parameters.first, let second = parameters.last else {
                context.refuse(clause, message)
                return nil
            }
            for parameter in parameters {
                if let ellipsis = parameter.ellipsis {
                    context.refuse(ellipsis, "Variadic arguments are not supported")
                    return nil
                }
                if Argument(parameter.type) == nil {
                    context.refuse(
                        parameter.type,
                        message,
                        fixIts: [
                            .replacing(
                                parameter.type,
                                with: ("String" as TypeSyntax)
                                    .with(\.trailingTrivia, parameter.type.trailingTrivia),
                                "Replace '\(parameter.type.trimmedDescription)' with 'String'"
                            )
                        ]
                    )
                }
            }
            guard let argument = Argument(first.type), let other = Argument(second.type) else { return nil }
            guard argument == other else {
                context.refuse(
                    clause,
                    message,
                    fixIts: [
                        .replacing(
                            second.type,
                            with: first.type.trimmed.with(\.trailingTrivia, second.type.trailingTrivia),
                            "Replace '\(second.type.trimmedDescription)' with '\(first.type.trimmedDescription)'"
                        )
                    ]
                )
                return nil
            }
            return (first, second, argument)
        }
    }
#endif
