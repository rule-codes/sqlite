import SwiftDiagnostics
public import SwiftSyntax
public import SwiftSyntaxMacros

extension Expansion {
    public enum Isolation {}
}

extension Expansion.Isolation: DeclarationMacro {
    public static func expansion(
        of node: some FreestandingMacroExpansionSyntax,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        []
    }
}
