#if Syntax
    public import Algebra_Shape_Syntax

    extension Algebra.Shape.Syntax.Requirements {
        public enum Visibility: Sendable, Equatable {
            case exposed
            case hidden
        }
    }
#endif
