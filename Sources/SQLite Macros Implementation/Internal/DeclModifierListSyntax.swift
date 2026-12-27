#if SQL
    import SwiftSyntax

    extension DeclModifierListSyntax {
        var access: String {
            var access = ""
            for modifier in self where modifier.detail == nil {
                switch modifier.name.tokenKind {
                case .keyword(.private), .keyword(.fileprivate), .keyword(.internal), .keyword(.package),
                    .keyword(.public):
                    access = "\(modifier.name.text) "

                default:
                    continue
                }
            }
            return access
        }

        var isStatic: Bool {
            contains { $0.name.tokenKind == .keyword(.static) }
        }

        var isNonisolated: Bool {
            contains { $0.name.tokenKind == .keyword(.nonisolated) }
        }
    }
#endif
