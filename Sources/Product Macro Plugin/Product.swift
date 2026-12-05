#if Macro
    import Algebra_Shape_Macro_Support
    import Product_Syntax
    import SwiftSyntax
    import SwiftSyntaxMacros

    struct Product {}

    extension Product: PeerMacro {
        static func expansion(
            of node: AttributeSyntax,
            providingPeersOf declaration: some DeclSyntaxProtocol,
            in _: some MacroExpansionContext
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
            return Product.Derivation.peers(of: analysis)
        }
    }
#endif
