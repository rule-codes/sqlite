#if SQL
    import SwiftSyntax

    extension Plugin.Function.Call {
        struct Output {
            let written: String
            let represented: String
            let expression: String
            let isVoid: Bool

            init(_ clause: ReturnClauseSyntax?, as representation: FunctionTypeSyntax?) {
                written = clause?.type.trimmedDescription ?? "Swift.Void"
                represented = representation?.returnClause.type.trimmedDescription ?? written
                expression = "some SQL::SQL.Query.Expression<\(represented)>"
                isVoid = clause == nil
            }
        }
    }
#endif
