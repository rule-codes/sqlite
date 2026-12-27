#if SQL
    public import SwiftSyntax
    public import SwiftSyntaxMacros

    extension Plugin.Isolation {
        public enum Main {}
    }

    extension Plugin.Isolation.Main: DeclarationMacro {
        public static func expansion(
            of node: some FreestandingMacroExpansionSyntax,
            in context: some MacroExpansionContext
        ) throws -> [DeclSyntax] {
            let (macro, declaration) =
                switch node.arguments.first?.label?.text {
                case "collation": ("DatabaseCollation", "func")
                case "property": ("DatabaseFunction", "var")
                default: ("DatabaseFunction", "func")
                }
            context.refuse(
                node,
                "'@\(macro)' must be 'nonisolated \(declaration)' when default isolation is '@MainActor'"
            )
            return []
        }
    }
#endif
