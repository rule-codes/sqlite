#if SQL
    import SwiftSyntax
    import SwiftSyntaxMacros

    extension Plugin {
        struct Peer {
            let name: String
            let reference: String
            let type: String
            let attributes: String
            let access: String
            let `static`: String
            let isolation: String
            let owner: Owner

            init(
                _ name: TokenSyntax,
                attributes: AttributeListSyntax,
                modifiers: DeclModifierListSyntax,
                in context: some MacroExpansionContext
            ) {
                self.name = name.trimmedDescription.withoutBackticks
                reference = name.trimmedDescription
                type = context.unique(self.name)
                self.attributes = attributes.isEmpty ? "" : "\(attributes.trimmed)\n"
                access = modifiers.access
                `static` = modifiers.isStatic ? "static " : ""
                isolation = modifiers.isNonisolated ? "nonisolated " : ""
                owner = modifiers.isStatic ? .none : Owner(context.lexicalContext)
            }
        }
    }

    extension Plugin.Peer {
        func probe(_ name: String) -> String {
            """
            #if DEBUG
            \(isolation)\(`static`)func \(name)() {}
            #endif
            """
        }

        func projection(check: String, capturing capture: String) -> String {
            let value =
                switch owner {
                case .none: "\(type)()"
                case .instance: "\(type)(self)"
                case .scope: "\(type)\(capture)"
                }
            return """
                \(attributes)\(access)\(`static`)nonisolated var $\(name): \(type) {
                \(check)return \(value)
                }
                """
        }

        func thunk(_ name: String, _ signature: String, calling call: String) -> String {
            """
            \(attributes)\(access)\(`static`)nonisolated func \(name)\(signature) {
            \(call)
            }
            """
        }

        func witness(_ conformances: String, _ members: String) -> String {
            """
            \(attributes)\(access)nonisolated struct \(type): \(conformances) {
            \(members)
            }
            """
        }

        func storage(body: String) -> String {
            switch owner {
            case .none:
                """
                public init() {
                }
                """

            case .instance(let base, let isWeak):
                """
                private \(isWeak ? "weak var" : "let") base: \(base)\(isWeak ? "?" : "")
                public init(_ base: \(base)) {
                self.base = base
                }
                """

            case .scope:
                """
                public let body: \(body)
                public init(_ body: @escaping \(body)) {
                self.body = body
                }
                """
            }
        }

        func guarding(_ failure: (_ message: String) -> String) -> String {
            guard case .instance(let base, isWeak: true) = owner else { return "" }
            let message = #"""
                """
                Failed to invoke '\#(reference)'; '\#(base)' was deallocated
                """
                """#
            return """
                guard let base else {
                \(failure(message))
                }

                """
        }
    }
#endif
