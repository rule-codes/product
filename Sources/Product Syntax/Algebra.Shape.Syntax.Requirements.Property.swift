#if Syntax
    public import SwiftSyntax
    public import Algebra_Shape_Macro_Support

    extension Algebra.Shape.Syntax.Requirements {
        // UNFROZEN: a record of syntax fields still being designed.
        public struct Property {
            public let declaration: VariableDeclSyntax
            public let name: TokenSyntax
            public let type: TypeSyntax
        }
    }
#endif
