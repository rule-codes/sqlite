#if SQL
    import SwiftSyntaxBuilder

    extension SyntaxExpressibleByStringInterpolation {
        init(source: String) {
            self.init(stringLiteral: source)
        }
    }
#endif
