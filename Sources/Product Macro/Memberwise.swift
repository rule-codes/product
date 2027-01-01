#if Macro
    @attached(member, names: named(init))
    public macro Memberwise() = #externalMacro(module: "Product_Macro_Plugin", type: "Memberwise")

    @attached(peer)
    public macro Default(_ value: Any?) = #externalMacro(module: "Product_Macro_Plugin", type: "Default")

    @attached(peer)
    public macro Default(_ value: [Never: Never]) = #externalMacro(module: "Product_Macro_Plugin", type: "Default")
#endif
