#if Macro
    import Algebra_Shape_Syntax
    import Product_Syntax
    import SwiftSyntax
    import SwiftSyntaxMacros

    struct Product {}

    extension Product: PeerMacro {
        static func expansion(
            of node: AttributeSyntax,
            providingPeersOf declaration: some DeclSyntaxProtocol,
            in context: some MacroExpansionContext
        ) throws -> [DeclSyntax] {
            guard let declaration = declaration.as(ProtocolDeclSyntax.self) else {
                throw MacroExpansionErrorMessage("@Product applies to a protocol declaration only.")
            }
            let analysis = Algebra.Shape.Syntax.Requirements(declaration)
            guard analysis.diagnostics.isEmpty else {
                throw MacroExpansionErrorMessage(
                    "@Product cannot represent every requirement: \(analysis.diagnostics.joined(separator: "; "))."
                )
            }
            let inherited = Product.Derivation.Access(extension: context.lexicalContext)?.keyword ?? ""
            return Product.Derivation.peers(of: analysis, inheriting: inherited)
        }
    }
#endif
