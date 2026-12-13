#if Syntax
    public import SwiftSyntax
    public import Algebra_Shape_Macro_Support

    extension Algebra.Shape.Syntax.Requirements {
        // UNFROZEN: a record of syntax fields still being designed.
        public struct Associated {
            public let declaration: AssociatedTypeDeclSyntax
            public let name: TokenSyntax
            public let constraint: TypeSyntax?
        }
    }
#endif
