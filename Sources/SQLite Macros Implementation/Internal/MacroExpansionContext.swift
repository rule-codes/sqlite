#if SQL
    import SwiftDiagnostics
    import SwiftSyntax
    import SwiftSyntaxMacros

    extension MacroExpansionContext {
        func refuse(_ node: some SyntaxProtocol, _ message: String, fixIts: [FixIt] = []) {
            diagnose(
                Diagnostic(node: node, message: MacroExpansionErrorMessage(message), fixIts: fixIts)
            )
        }

        func unique(_ name: String) -> String {
            makeUniqueName(name).text
        }

        func check(_ label: String, _ reference: String, for node: AttributeSyntax) -> String {
            let check = "#SQLiteIsolationCheck(\(label): \(reference))"
            guard
                let location = location(of: node, at: .afterLeadingTrivia, filePathMode: .filePath),
                let literal = location.file.as(StringLiteralExprSyntax.self)
            else {
                return """
                    #if DEBUG
                    \(check)
                    #endif

                    """
            }
            let file = literal.segments
                .compactMap { $0.as(StringSegmentSyntax.self)?.content.text }
                .joined()
                .split(separator: "\\", omittingEmptySubsequences: false)
                .joined(separator: "/")
            return """
                #if DEBUG
                #sourceLocation(file: "\(file)", line: \(location.line))
                \(check)
                #sourceLocation()
                #endif

                """
        }
    }
#endif
