#if SQL
    import SwiftSyntax

    extension FunctionParameterSyntax {
        func argument(_ value: String) -> String {
            firstName.tokenKind == .wildcard ? value : "\(firstName.text): \(value)"
        }
    }
#endif
