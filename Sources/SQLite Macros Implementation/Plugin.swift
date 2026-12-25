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
    // Without the trait SQL the package gives no macro; the plugin still needs an entry point to link.
    @main
    @frozen public enum Plugin {
        public static func main() {}
    }
#endif
