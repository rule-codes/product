#if Syntax
    public import Operation_Syntax
    public import Algebra_Shape_Syntax

    extension Algebra.Shape.Syntax.Requirements {
        // UNFROZEN: kinds of protocol requirement; subscripts and initializers may join.
        public enum Coordinate: Sendable {
            case function(Operation.Signature)
            case associatedType(Associated)
            case property(Property)
        }
    }
#endif
