#if SQL
    import SwiftSyntax

    extension Plugin.Peer {
        enum Owner {
            case none
            case instance(String, isWeak: Bool)
            case scope
        }
    }

    extension Plugin.Peer.Owner {
        init(_ context: [Syntax]) {
            let enclosing = context.first
            self =
                if let declaration = enclosing?.as(ClassDeclSyntax.self) {
                    .instance(declaration.typeDescription, isWeak: true)
                } else if let declaration = enclosing?.as(StructDeclSyntax.self) {
                    .instance(declaration.typeDescription, isWeak: false)
                } else if let declaration = enclosing?.as(EnumDeclSyntax.self) {
                    .instance(declaration.typeDescription, isWeak: false)
                } else if enclosing == nil {
                    .none
                } else {
                    .scope
                }
        }
    }
#endif
