#if Macro
    import SwiftCompilerPlugin
    import SwiftSyntaxMacros

    @main struct Plugin: CompilerPlugin {
        let providingMacros: [any SwiftSyntaxMacros.Macro.Type] = [
            Product.self, Memberwise.self, Default.self, Draft.self, Structural.self,
        ]
    }
#else
    @main enum Plugin {}

    extension Plugin {
        static func main() {}
    }
#endif
