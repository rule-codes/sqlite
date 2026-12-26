#if SQL
    public import SwiftCompilerPlugin
    public import SwiftSyntaxMacros

    @main
    @frozen public struct Plugin: CompilerPlugin {
        public let providingMacros: [any Macro.Type] = [
            Plugin.Collation.self,
            Plugin.Function.self,
            Plugin.Isolation.self,
            Plugin.Isolation.Main.self,
        ]

        public init() {}
    }
#else
    @main
    public enum Plugin {}

    extension Plugin {
        public static func main() {}
    }
#endif
