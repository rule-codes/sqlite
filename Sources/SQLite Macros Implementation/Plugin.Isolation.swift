import SwiftDiagnostics
public import SwiftSyntax
public import SwiftSyntaxMacros

extension Plugin {
    @frozen public enum Isolation {}
}

extension Plugin.Isolation: DeclarationMacro {
    public static func expansion(
        of node: some FreestandingMacroExpansionSyntax,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        []
    }
}
