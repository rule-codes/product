#if Macro
    import SwiftSyntax

    extension Structural.Analysis {
        struct Case {
            let name: String
            let payloads: [TypeSyntax]
        }
    }
#endif
