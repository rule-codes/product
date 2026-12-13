#if Macro
    import SwiftSyntax

    extension Structural.Analysis {
        struct Case {
            let name: String
            let arity: Int
            let payloads: [TypeSyntax]
        }
    }
#endif
