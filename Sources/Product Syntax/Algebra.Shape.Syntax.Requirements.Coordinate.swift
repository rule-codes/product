#if Syntax
    public import Operation_Syntax
    public import Algebra_Shape_Macro_Support

    extension Algebra.Shape.Syntax.Requirements {
        // UNFROZEN: kinds of protocol requirement; subscripts and initializers may join.
        public enum Coordinate {
            case function(Operation.Signature)
            case associatedType(Associated)
            case property(Property)
        }
    }
#endif
