#if Macro
    import SwiftSyntax
    import SwiftSyntaxMacros

    struct Memberwise {}

    extension Memberwise: MemberMacro {
        static func expansion(
            of node: AttributeSyntax,
            providingMembersOf declaration: some DeclGroupSyntax,
            conformingTo protocols: [TypeSyntax],
            in context: some MacroExpansionContext
        ) throws -> [DeclSyntax] {
            try Product.Derivation.Value.memberwise(declaration, context: context.lexicalContext)
        }
    }
#endif
