#if Macro
    import Algebra_Shape_Syntax
    import Product_Syntax
    import SwiftParser
    import SwiftSyntax
    import Testing

    @testable import Product_Macro_Plugin

    private func parsed<Node: DeclSyntaxProtocol>(_ source: String, as type: Node.Type) throws -> Node {
        try #require(Parser.parse(source: source).statements.first?.item.as(type))
    }

    @Suite struct `Refusal Tests` {
        @Test(arguments: [
            "protocol P { func f(_ x: @autoclosure () -> Int) }",
            "protocol P { func f(x: some Equatable) }",
            "protocol P<A> where A: Hashable { associatedtype A }",
            "protocol P: AnyObject { func f() }",
            "protocol P: class { func f() }",
            "protocol P { var other: Self { get } }",
            "protocol P { var other: (Int, Self?) { get } }",
            "protocol P { associatedtype A: ~Copyable\n var a: A { get } }",
            "protocol P { func f(_ x: Self.Element) }",
        ])
        func `a requirement the product cannot hold is diagnosed`(source: String) throws {
            let analysis = Algebra.Shape.Syntax.Requirements(try parsed(source, as: ProtocolDeclSyntax.self))

            #expect(!analysis.diagnostics.isEmpty)
        }

        @Test(arguments: [
            "protocol P: CustomStringConvertible { var description: String { get } }",
            "protocol P: Identifiable, Sendable { var id: Int { get } }",
            "protocol P { var all: [Self] { get }\n var make: () -> Self { get } }",
        ])
        func `a requirement the product holds is not diagnosed`(source: String) throws {
            let analysis = Algebra.Shape.Syntax.Requirements(try parsed(source, as: ProtocolDeclSyntax.self))

            #expect(analysis.diagnostics.isEmpty)
        }

        @Test
        func `a protocol composed with Sendable stores sendable closures`() throws {
            let analysis = Algebra.Shape.Syntax.Requirements(
                try parsed("protocol P: Sendable & Hashable { func f() }", as: ProtocolDeclSyntax.self)
            )

            #expect(try analysis.storage().fields.map(\.type) == ["@Sendable () -> Swift.Void"])
        }

        @Test(arguments: [
            "struct S { var a: some Equatable = 1 }"
        ])
        func `an opaque stored type is diagnosed`(source: String) throws {
            let structure = try parsed(source, as: StructDeclSyntax.self)

            #expect(throws: Algebra.Shape.Failure.self) { try Product.Derivation.Value.memberwise(structure) }
        }

        @Test
        func `a draft of a possibly noncopyable field is diagnosed`() throws {
            let structure = try parsed("struct S<T: ~Copyable>: ~Copyable { var t: T }", as: StructDeclSyntax.self)

            #expect(throws: Algebra.Shape.Failure.self) { try Product.Derivation.Value.draft(structure, excluding: []) }
        }

        @Test
        func `a draft writes no more than its properties allow`() throws {
            let structure = try parsed(
                "public struct S { public private(set) var a: Int\n private var secret: Int = 1 }",
                as: StructDeclSyntax.self
            )
            let draft = try Product.Derivation.Value.draft(structure, excluding: []).map(\.description)

            #expect(draft.count == 3)
            #expect(draft.allSatisfy { $0.contains("fileprivate") && !$0.contains("public") })
        }

        @Test
        func `a draft of public readers keeps the reading public`() throws {
            let structure = try parsed("public struct S { public private(set) var a: Int }", as: StructDeclSyntax.self)
            let draft = try Product.Derivation.Value.draft(structure, excluding: []).map(\.description)

            #expect(draft.contains { $0.contains("public fileprivate(set) var draft") })
        }

        @Test(arguments: [
            "enum E<V: ~Copyable>: ~Copyable { case a(W<V>) }",
            "indirect enum E<V: ~Copyable>: ~Copyable { case a(E<V>) }",
            "enum E<V: ~Copyable>: ~Copyable { case a(() -> V) }",
            "enum E<V: ~Copyable>: ~Copyable { case a(V.Type) }",
            "enum E<V: ~Copyable>: ~Copyable { case a(V)\n #if DEBUG\n case b\n #endif\n }",
        ])
        func `a sum whose capabilities cannot be stated is diagnosed`(source: String) throws {
            let enumeration = try parsed(source, as: EnumDeclSyntax.self)

            #expect(throws: Algebra.Shape.Failure.self) {
                try Structural.Analysis(enumeration, type: TypeSyntax(IdentifierTypeSyntax(name: .identifier("E"))))
            }
        }

        @Test
        func `the product of a protocol in a public extension has public members`() throws {
            let namespace = try parsed("public extension N { protocol P { func f() } }", as: ExtensionDeclSyntax.self)
            let declaration = try #require(namespace.memberBlock.members.first?.decl.as(ProtocolDeclSyntax.self))
            let inherited = try #require(Product.Derivation.Access(extension: [Syntax(namespace)]))
            let peers = Product.Derivation.peers(of: Algebra.Shape.Syntax.Requirements(declaration), inheriting: inherited.keyword)
            let product = try #require(peers.first?.as(StructDeclSyntax.self))

            #expect(product.modifiers.isEmpty)
            #expect(product.memberBlock.description.contains("public func f()"))
        }
    }
#endif
