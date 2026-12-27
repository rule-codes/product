#if Macro
    import Algebra_Shape_Syntax
    import SwiftSyntax
    import SwiftSyntaxMacros

    struct Default {}

    extension Default: PeerMacro {
        static func expansion(
            of node: AttributeSyntax,
            providingPeersOf declaration: some DeclSyntaxProtocol,
            in context: some MacroExpansionContext
        ) throws -> [DeclSyntax] {
            guard let variable = declaration.as(VariableDeclSyntax.self), variable.bindingSpecifier.tokenKind == .keyword(.let),
                variable.bindings.allSatisfy({ $0.initializer == nil })
            else {
                throw Algebra.Shape.Failure("Default is for a constant without an initial value; a variable states its own.")
            }
            return []
        }
    }
#endif
