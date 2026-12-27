#if Macro
    import Algebra_Shape_Syntax
    import Operation_Syntax
    import Product_Syntax
    import SwiftParser
    import SwiftSyntax
    import Testing

    private func requirements(_ source: String) throws -> Algebra.Shape.Syntax.Requirements {
        Algebra.Shape.Syntax.Requirements(
            try #require(Parser.parse(source: source).statements.first?.item.as(ProtocolDeclSyntax.self))
        )
    }

    @Suite struct `Requirements Tests` {
        @Test(arguments: [
            ("init()", ["`init()` is not an operation or getter-only product coordinate"]),
            ("func + (a: Int, b: Int) -> Int", ["`+` is an operator requirement"]),
            ("func f()\n func f()", ["`f()` duplicates another product coordinate"]),
            ("@objc func f()", ["`f` has attributes whose effects cannot be represented by the product field"]),
            ("mutating func f()", ["`f` has receiver or type modifiers whose effects cannot be represented by the product field"]),
            ("func f<T>(_ x: T)", ["`f` is generic; stored operation fields cannot be generic"]),
            ("func f(_ x: () throws -> Void) rethrows", ["`f` is rethrowing; stored function values cannot express rethrows"]),
            ("func f(_ x: Self)", ["`f` refers to Self, which would change meaning on the generated product"]),
            ("func f(_ x: Self.Element)", ["`f` refers to Self, which would change meaning on the generated product"]),
            ("func f(_: Int)", ["`f` has an unnamed parameter that cannot be forwarded"]),
            ("func f(@Builder x: Int)", ["`f` has a parameter convention whose effects cannot yet be represented"]),
            ("func f(x: isolated Worker)", ["`f` has an unsupported parameter type specifier"]),
            ("func f(x: Int...)", ["`f` has a variadic parameter; stored function values cannot be variadic"]),
            ("func f(x: @autoclosure () -> Int)", ["`f` has an `@autoclosure` parameter, which forwarding cannot pass on unevaluated"]),
            ("func f(x: some Equatable)", ["`f` has a `some` parameter; stored function values cannot be generic"]),
            ("func f(x: Int = 1)", ["`f` has a default argument that would be lost by the product field"]),
        ])
        func `an operation the product cannot store is refused with its reason`(member: String, reasons: [String]) throws {
            #expect(try requirements("protocol P { \(member) }").diagnostics == reasons)
        }

        @Test
        func `an operation may name an associated type through Self`() throws {
            let shape = try requirements("protocol P { associatedtype A\n func f(_ x: Self.A) -> Self.A }")

            #expect(shape.diagnostics.isEmpty)
            #expect(shape.functions.map(\.closure.trimmedDescription) == ["(Self.A) -> Self.A"])
        }

        @Test(arguments: [
            ("associatedtype A\n associatedtype A", ["`A` duplicates another product coordinate"]),
            ("@objc associatedtype A", ["`A` has attributes or modifiers that are not plain product structure"]),
            ("private associatedtype A", ["`A` has attributes or modifiers that are not plain product structure"]),
            ("associatedtype A = Int", ["`A` has a default or where clause that the product family cannot preserve"]),
            ("associatedtype A where A: Hashable", ["`A` has a default or where clause that the product family cannot preserve"]),
        ])
        func `an associated type the product cannot keep is refused with its reason`(member: String, reasons: [String]) throws {
            #expect(try requirements("protocol P { \(member) }").diagnostics == reasons)
        }

        @Test(arguments: [
            ("let a: Int", ["`let a: Int` is not a getter-only property requirement"]),
            ("var a: Int", ["`var a: Int` is not a getter-only property requirement"]),
            ("var a: Int { 1 }", ["`var a: Int { 1 }` is not a getter-only property requirement"]),
            ("var a: Int { get set }", ["`var a: Int { get set }` is not a getter-only property requirement"]),
            ("static var a: Int { get }", ["`a` has attributes or modifiers that are not plain product structure"]),
            ("@objc var a: Int { get }", ["`a` has attributes or modifiers that are not plain product structure"]),
            ("var a: Int { get }\n var a: Int { get }", ["`a` duplicates another product coordinate"]),
        ])
        func `a property the product cannot hold is refused with its reason`(member: String, reasons: [String]) throws {
            #expect(try requirements("protocol P { \(member) }").diagnostics == reasons)
        }

        @Test(arguments: ["Self", "Self?", "Self!", "Optional<Self>", "(Int, Self)"])
        func `a property that stores Self directly is refused`(type: String) throws {
            #expect(
                try requirements("protocol P { var next: \(type) { get } }").diagnostics == [
                    "`next` is `Self`, which the product cannot store in itself"
                ]
            )
        }

        @Test(arguments: ["[Self]", "[Int: Self]", "Array<Self>", "InlineArray<3, Int>", "() -> Self", "Self.Element"])
        func `a property that holds Self behind another type is kept`(type: String) throws {
            #expect(try requirements("protocol P { var next: \(type) { get } }").diagnostics.isEmpty)
        }

        @Test(arguments: ["A", "Self.A", "A?", "A!", "(Int, A)", "[A]", "[A: Int]", "[Int: A]", "InlineArray<3, A>"])
        func `a property of a noncopyable associated type is refused`(type: String) throws {
            #expect(
                try requirements("protocol P { associatedtype A: ~Copyable\n var a: \(type) { get } }").diagnostics == [
                    "`a` has a noncopyable type, which the copyable product cannot store"
                ]
            )
        }

        @Test(arguments: ["B", "[B]", "Self.B", "Other.A", "[Int: B]", "(borrowing A) -> Int"])
        func `a property that stores no noncopyable value is kept`(type: String) throws {
            #expect(
                try requirements("protocol P { associatedtype A: ~Copyable\n associatedtype B: Hashable\n var a: \(type) { get } }").diagnostics.isEmpty
            )
        }

        @Test(arguments: [
            ("protocol P where A: Hashable { associatedtype A }", "a `where` clause on the protocol cannot be preserved by the product"),
            ("protocol P: AnyObject {}", "a class-bound protocol cannot be adopted by the product, which is a struct"),
            ("protocol P: class {}", "a class-bound protocol cannot be adopted by the product, which is a struct"),
        ])
        func `a protocol the product cannot adopt is refused with its reason`(source: String, reason: String) throws {
            #expect(try requirements(source).diagnostics == [reason])
        }

        @Test
        func `overloads are stored under names that no other coordinate has`() throws {
            let overloaded = try requirements(
                """
                protocol P {
                    func f(x: Int)
                    func f(y: Int)
                    func f_x()
                    func g(x: Int)
                    func h()
                    var f_y: Int { get }
                    var h: Int { get }
                    var h_: Int { get }
                }
                """
            )

            #expect(overloaded.diagnostics.isEmpty)
            #expect(overloaded.functions.map(\.storage) == ["f_x_", "f_y_", "f_x", "g", "h__"])
            #expect(try overloaded.storage().fields.map(\.name) == ["f_x_", "f_y_", "f_x", "g", "h__", "f_y", "h", "h_"])
        }

        @Test
        func `a storage name made longer is avoided by the next overload`() throws {
            let overloaded = try requirements(
                """
                protocol P {
                    func f(x: Int)
                    func f(x_: Int)
                    var f_x: Int { get }
                    var f_x_: Int { get }
                }
                """
            )

            #expect(overloaded.diagnostics.isEmpty)
            #expect(overloaded.functions.map(\.storage) == ["f_x__", "f_x___"])
        }

        @Test
        func `an unlabelled operation is given without its name`() throws {
            let record = try requirements("protocol P { func f()\n func g() }").storage(unlabelled: ["f"])

            #expect(record.fields.map(\.label) == ["_", "g"])
        }

        @Test
        func `hidden operations are private fields under a name of their own`() throws {
            let shape = try requirements("protocol P { func f()\n var a: Int { get } }")
            let hidden = try shape.storage(functions: .hidden)
            let exposed = try shape.storage()

            #expect(hidden.fields.map(\.name) == ["`_f`", "a"])
            #expect(hidden.fields.map(\.access) == ["private ", nil])
            #expect(exposed.fields.map(\.name) == ["f", "a"])
            #expect(exposed.fields.map(\.access) == [nil, nil])
            #expect(exposed.fields.map(\.mutable) == [false, true])
        }

        @Test(arguments: [
            ("() -> Int", "@escaping () -> Int"),
            ("(() -> Int)", "@escaping (() -> Int)"),
            ("@Sendable () -> Int", "@escaping @Sendable () -> Int"),
            ("(() -> Int)?", "(() -> Int)?"),
            ("(() -> Int, Int)", "(() -> Int, Int)"),
            ("Int", "Int"),
        ])
        func `a stored function is an escaping argument`(type: String, argument: String) throws {
            let record = try requirements("protocol P { var a: \(type) { get } }").storage()

            #expect(record.fields.map(\.argument) == [argument])
        }
    }
#endif
