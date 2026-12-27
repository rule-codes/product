#if Macro
    import Algebra_Shape_Syntax
    import SwiftSyntax
    import SwiftSyntaxMacros

    struct Draft {}

    extension Draft: MemberMacro {
        static func expansion(
            of node: AttributeSyntax,
            providingMembersOf declaration: some DeclGroupSyntax,
            conformingTo protocols: [TypeSyntax],
            in context: some MacroExpansionContext
        ) throws -> [DeclSyntax] {
            let arguments = node.arguments?.as(LabeledExprListSyntax.self) ?? []
            let excluded = try arguments.map { argument throws(Algebra.Shape.Failure) -> String in
                guard let literal = argument.expression.as(StringLiteralExprSyntax.self), literal.segments.count == 1,
                    let text = literal.segments.first?.as(StringSegmentSyntax.self)
                else {
                    throw Algebra.Shape.Failure("Draft exclusions must be literal stored-property names.")
                }
                return text.content.text
            }

            return try Product.Derivation.Value.draft(declaration, excluding: excluded, context: context.lexicalContext)
        }
    }
#endif
