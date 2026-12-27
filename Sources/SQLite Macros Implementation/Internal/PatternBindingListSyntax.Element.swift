#if SQL
    import SwiftSyntax

    extension PatternBindingListSyntax.Element {
        var getter: (throws: Bool, asyncSpecifier: TokenSyntax?)? {
            switch accessorBlock?.accessors {
            case .getter:
                return (false, nil)

            case .accessors(let accessors):
                for accessor in accessors
                where accessor.accessorSpecifier.tokenKind == .keyword(.get) && accessor.body != nil {
                    return (
                        accessor.effectSpecifiers?.throwsClause != nil,
                        accessor.effectSpecifiers?.asyncSpecifier
                    )
                }
                return nil

            case nil:
                return nil
            }
        }
    }
#endif
