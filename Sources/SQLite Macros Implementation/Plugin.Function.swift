#if SQL
    public import SwiftSyntax
    import SwiftSyntaxBuilder
    public import SwiftSyntaxMacros

    extension Plugin {
        public enum Function {}
    }

    extension Plugin.Function: PeerMacro {
        public static func expansion<D: DeclSyntaxProtocol, C: MacroExpansionContext>(
            of node: AttributeSyntax,
            providingPeersOf declaration: D,
            in context: C
        ) throws -> [DeclSyntax] {
            let texts: [String]
            if let declaration = declaration.as(VariableDeclSyntax.self), let property = Property(declaration) {
                texts = property.expansion(of: node, in: context)
            } else if let declaration = declaration.as(FunctionDeclSyntax.self) {
                texts = expansion(of: node, for: declaration, in: context)
            } else {
                context.refuse(declaration, "'@DatabaseFunction' must be applied to a function or computed property")
                texts = []
            }
            return texts.map(DeclSyntax.init(source:))
        }

        static func isSynchronous(
            _ async: TokenSyntax?,
            _ kind: String,
            in context: some MacroExpansionContext
        ) -> Bool {
            guard let async else { return true }
            context.refuse(
                async,
                "'@DatabaseFunction' \(kind) cannot be asynchronous",
                fixIts: [.replacing(async, with: TokenSyntax(""), "Remove 'async'")]
            )
            return false
        }

        static func failing(_ body: String) -> String {
            """
            do {
            \(body)
            } catch {
            throw ISO.`9075`.`2`.Value.Failure(error)
            }
            """
        }

        private static func expansion(
            of node: AttributeSyntax,
            for declaration: FunctionDeclSyntax,
            in context: some MacroExpansionContext
        ) -> [String] {
            let effects = declaration.signature.effectSpecifiers
            let parameters = declaration.signature.parameterClause.parameters
            guard
                isSynchronous(effects?.asyncSpecifier, "functions", in: context),
                let arguments = Plugin.Arguments(
                    of: node,
                    name: declaration.name.trimmedDescription.withoutBackticks,
                    labels: ["as", "isDeterministic"],
                    in: context
                )
            else { return [] }
            var representation: FunctionTypeSyntax?
            if let expression = arguments.representation {
                guard let type = function(expression), type.parameters.count == parameters.count else {
                    context.refuse(expression, "Argument must be a function type literal mapping to this function")
                    return []
                }
                representation = type
            }
            if let ellipsis = parameters.lazy.compactMap(\.ellipsis).first {
                context.refuse(ellipsis, "Variadic arguments are not supported")
                return []
            }

            guard
                let call = Call(aggregating: declaration.signature, as: representation)
                    ?? Call(of: declaration.signature, as: representation, in: context)
            else { return [] }

            let peer = Plugin.Peer(
                declaration.name,
                attributes: declaration.attributes.removing("DatabaseFunction"),
                modifiers: declaration.modifiers,
                in: context
            )
            let thunk = context.unique(peer.name)
            let isThrowing = effects?.throwsClause != nil
            let attempt = isThrowing ? "try " : ""

            let effect = effects.map { " \($0.trimmed)" } ?? ""

            var texts: [String] = []
            var checked = peer.reference
            if call.isAggregate {
                checked = context.unique("\(peer.name)IsolationProbe")
                texts.append(peer.probe(checked))
            }
            texts.append(
                peer.projection(
                    check: context.check("function", checked, for: node),
                    capturing: call.row.map { " {\n\(attempt)\(peer.reference)(\($0.capture))\n}" }
                        ?? "(\(peer.reference))"
                )
            )
            let invocation: String
            switch peer.owner {
            case .none:
                let numbered = parameters.enumerated()
                let types = numbered.map { "_ arg\($0): \($1.type.trimmed)" }.joined(separator: ", ")
                let values = numbered.map { $1.argument("arg\($0)") }.joined(separator: ", ")
                texts.append(
                    peer.thunk(
                        thunk,
                        "(\(types))\(isThrowing ? " throws" : "") -> \(call.output.written)",
                        calling: "\(attempt)\(peer.reference)(\(values))"
                    )
                )
                invocation = "\(attempt)\(thunk)(\(call.values))"

            case .instance:
                invocation = "\(attempt)base.\(peer.reference)(\(call.labeledValues))"

            case .scope:
                invocation = "\(attempt)self.body(\(call.values))"
            }
            var body =
                call.output.isVoid
                ? "\(invocation)\nreturn .null"
                : "return \(call.output.represented)(\noutput: \(invocation)\n)\n.parameter"
            if isThrowing {
                body = "do {\n\(body)\n} catch {\nreturn .invalid(ISO.`9075`.`2`.Value.Failure(error))\n}"
            }
            body =
                peer.guarding {
                    """
                    return .invalid(
                    ISO.`9075`.`2`.Value.Failure(
                    SQLite_SQL::_DatabaseFunctionDeallocated(
                    \($0)
                    )
                    )
                    )
                    """
                } + body
            texts.append(
                peer.witness(
                    "SQLite_SQL::SQLite.Function.\(call.isAggregate ? "Aggregate" : "Scalar")",
                    """
                    public typealias Input = \(call.input)
                    public typealias Output = \(call.output.represented)
                    public var name: Swift.String {
                    \(StringLiteralExprSyntax(content: arguments.name))
                    }
                    public var argumentCount: Swift.Int? {
                    \(call.count)
                    }
                    public var isDeterministic: Swift.Bool {
                    \(arguments.isDeterministic)
                    }
                    \(peer.storage(body: "(\(call.bodyParameters))\(effect) -> \(call.output.written)"))
                    \(call.methods(invoking: body))
                    """
                )
            )
            return texts
        }

        private static func function(_ expression: ExprSyntax) -> FunctionTypeSyntax? {
            guard
                let elements = expression.as(MemberAccessExprSyntax.self)?.base?.as(TupleExprSyntax.self)?.elements,
                elements.count == 1, let element = elements.first
            else { return nil }
            return TypeSyntax(source: element.trimmedDescription).as(FunctionTypeSyntax.self)
        }
    }
#endif
