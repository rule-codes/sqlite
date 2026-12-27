#if SQL
    import SwiftSyntax

    extension TypeSyntax {
        var asQueryExpression: TypeSyntax {
            TypeSyntax(source: "some SQL::SQL.Query.Expression<\(trimmed)>\(trailingTrivia)")
        }

        var sequenceArguments: GenericArgumentClauseSyntax? {
            if let type = self.as(IdentifierTypeSyntax.self), type.name.text == "Sequence" {
                return type.genericArgumentClause
            }
            if let type = self.as(MemberTypeSyntax.self), type.name.text == "Sequence",
                type.baseType.as(IdentifierTypeSyntax.self)?.name.text == "Swift"
            {
                return type.genericArgumentClause
            }
            return nil
        }
    }
#endif
