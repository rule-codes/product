#if Macro
    @attached(member, names: named(Draft), named(draft), named(init))
    public macro Draft(excluding fields: String...) = #externalMacro(module: "Product_Macro_Plugin", type: "Draft")
#endif
