#if Macro
    import Product_Macro
    import Standard_Library_Extensions_Test_Support
    import Testing

    private enum Native {
        @Product
        protocol Ports: Sendable { func ready() -> Bool }
    }

    @Test(.hang) private func `protocol native sendable controls product storage`() async {
        let value = Native.Product(ready: { true })
        #expect(await Task.detached { value.ready() }.value)
    }
#endif
