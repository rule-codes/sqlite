#if SQL
    import SwiftDiagnostics
    import SwiftSyntax
    import SwiftSyntaxMacros

    extension FixIt {
        static func replacing(
            _ old: some SyntaxProtocol,
            with new: some SyntaxProtocol,
            _ message: String
        ) -> FixIt {
            .replace(message: MacroExpansionFixItMessage(message), oldNode: old, newNode: new)
        }
    }
#endif
