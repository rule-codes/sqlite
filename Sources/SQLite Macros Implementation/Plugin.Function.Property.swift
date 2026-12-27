#if SQL
    import SwiftSyntax
    import SwiftSyntaxBuilder
    import SwiftSyntaxMacros

    extension Plugin.Function {
        struct Property {
            let declaration: VariableDeclSyntax
            let name: TokenSyntax
            let type: String
            let isThrowing: Bool
            let async: TokenSyntax?

            init?(_ declaration: VariableDeclSyntax) {
                guard
                    let binding = declaration.bindings.first,
                    let type = binding.typeAnnotation?.type,
                    let getter = binding.getter,
                    let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier
                else { return nil }
                self.declaration = declaration
                self.name = name
                self.type = type.trimmedDescription
                isThrowing = getter.throws
                async = getter.asyncSpecifier
            }
        }
    }

    extension Plugin.Function.Property {
        func expansion(of node: AttributeSyntax, in context: some MacroExpansionContext) -> [String] {
            guard
                Plugin.Function.isSynchronous(async, "properties", in: context),
                let arguments = Plugin.Arguments(
                    of: node,
                    name: name.trimmedDescription.withoutBackticks,
                    labels: ["as", "isDeterministic"],
                    in: context
                )
            else { return [] }
            var output = type
            if let expression = arguments.representation {
                guard
                    let access = expression.as(MemberAccessExprSyntax.self),
                    access.declName.baseName.tokenKind == .keyword(.self),
                    let base = access.base
                else {
                    context.refuse(expression, "Argument must be a type literal")
                    return []
                }
                output = base.trimmedDescription
            }

            let peer = Plugin.Peer(
                name,
                attributes: declaration.attributes.removing("DatabaseFunction"),
                modifiers: declaration.modifiers,
                in: context
            )
            let attempt = isThrowing ? "try " : ""
            let effect = isThrowing ? " throws" : ""
            let probe = context.unique("\(peer.name)IsolationProbe")
            var texts = [
                peer.probe(probe),
                peer.projection(
                    check: context.check("property", probe, for: node),
                    capturing: " { \(attempt)\(peer.reference) }"
                ),
            ]
            let value: String
            switch peer.owner {
            case .none:
                let thunk = context.unique(peer.name)
                texts.append(
                    peer.thunk(thunk, "()\(effect) -> \(type)", calling: "\(attempt)\(peer.reference)")
                )
                value = "\(thunk)()"

            case .instance:
                value = "base.\(peer.reference)"

            case .scope:
                value = "self.body()"
            }
            let prologue = peer.guarding { "throw SQLite_SQL::_DatabaseFunctionDeallocated(\n\($0)\n)" }
            let body = "\(prologue)return \(output)(\noutput: \(attempt)\(value)\n)\n.parameter"
            texts.append(
                peer.witness(
                    "SQLite_SQL::SQLite.Function.Scalar, SQL::SQL.Query.Expression",
                    """
                    public typealias Input = ()
                    public typealias Output = \(output)
                    public typealias QueryValue = Output
                    public var name: Swift.String {
                    \(StringLiteralExprSyntax(content: arguments.name))
                    }
                    public var argumentCount: Swift.Int? { 0 }
                    public var isDeterministic: Swift.Bool {
                    \(arguments.isDeterministic)
                    }
                    \(peer.storage(body: "()\(effect) -> \(type)"))
                    public func invoke(
                    _ decoder: inout some SQL::SQL.Query.Decoder
                    ) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value {
                    \(isThrowing || !prologue.isEmpty ? Plugin.Function.failing(body) : body)
                    }
                    public var fragment: ISO.`9075`.`2`.Fragment {
                    "\\(quote: self.name)()"
                    }
                    """
                )
            )
            return texts
        }
    }
#endif
