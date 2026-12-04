#if Macro
    @attached(member, names: named(init))
    public macro Memberwise() = #externalMacro(module: "Product_Macro_Plugin", type: "Memberwise")
#endif
