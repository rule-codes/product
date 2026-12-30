#if Syntax
    public import SwiftSyntax
    public import Algebra_Shape_Syntax

    extension Algebra.Shape.Syntax.Requirements {
        // UNFROZEN: a record of syntax fields still being designed.
        public struct Property: Sendable {
            public let declaration: VariableDeclSyntax
            public let name: TokenSyntax
            public let type: TypeSyntax
        }
    }
#endif
