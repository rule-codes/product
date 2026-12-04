#if Macro
    @attached(peer, names: named(Product))
    public macro Product() = #externalMacro(module: "Product_Macro_Plugin", type: "Product")
#endif
