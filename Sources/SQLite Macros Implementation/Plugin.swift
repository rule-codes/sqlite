import SwiftCompilerPlugin
import SwiftSyntaxMacros

@main
struct Plugin: CompilerPlugin {
    let providingMacros: [any Macro.Type] = [
        Expansion.Collation.self,
        Expansion.Function.self,
        Expansion.Isolation.self,
        Expansion.Isolation.Main.self,
    ]
}
