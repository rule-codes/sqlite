#if SQL
    import SwiftSyntax

    extension NamedDeclSyntax where Self: WithGenericParametersSyntax {
        var typeDescription: String {
            guard let genericParameterClause else { return name.trimmedDescription }
            let parameters = genericParameterClause.parameters.map(\.name.text).joined(separator: ", ")
            return "\(name.trimmedDescription)<\(parameters)>"
        }
    }
#endif
