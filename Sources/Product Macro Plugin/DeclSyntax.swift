#if Macro
    import SwiftSyntax
    import SwiftSyntaxBuilder

    extension DeclSyntax {
        init(parsing source: String) { self.init(stringLiteral: source) }
    }
#endif
