public import SwiftCompilerPlugin
public import SwiftSyntaxMacros

/// The compiler plugin of the SQLite macros, and the namespace of the macros it expands, one type each.
@main
public struct Plugin: CompilerPlugin {
    public let providingMacros: [any Macro.Type] = [
        Plugin.Collation.self,
        Plugin.Function.self,
        Plugin.Isolation.self,
        Plugin.Isolation.Main.self,
    ]

    public init() {}
}
