#if Macro
    @attached(
        extension,
        conformances: Swift::Equatable,
        Swift::Hashable,
        Swift::Sendable,
        Swift::Copyable,
        names: named(==),
        named(hash(into:))
    )
    public macro _Structural() = #externalMacro(module: "Product_Macro_Plugin", type: "Structural")
#endif
