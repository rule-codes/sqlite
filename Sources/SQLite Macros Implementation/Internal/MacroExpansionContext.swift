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
                let location = location(of: node, at: .afterLeadingTrivia, filePathMode: .filePath)
            else {
                return """
                    #if DEBUG
                    \(check)
                    #endif

                    """
            }
            return """
                #if DEBUG
                #sourceLocation(file: \(location.file), line: \(location.line))
                \(check)
                #sourceLocation()
                #endif

                """
        }
    }
#endif
