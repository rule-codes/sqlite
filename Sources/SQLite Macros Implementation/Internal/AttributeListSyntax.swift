#if SQL
    import SwiftSyntax

    extension AttributeListSyntax {
        func removing(_ name: String) -> AttributeListSyntax {
            filter {
                $0.as(AttributeSyntax.self)?.attributeName.as(IdentifierTypeSyntax.self)?.name.text != name
            }
        }
    }
#endif
