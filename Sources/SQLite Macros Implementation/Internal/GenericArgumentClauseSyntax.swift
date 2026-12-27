#if SQL
    import SwiftSyntax

    extension GenericArgumentClauseSyntax {
        var type: TypeSyntax? {
            guard arguments.count == 1, case .type(let type)? = arguments.first?.argument else { return nil }
            return type
        }
    }
#endif
