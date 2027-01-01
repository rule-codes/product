#if (os(macOS) || os(Linux)) && !DEBUG
    import Algebra_Shape_Syntax
    import Benchmark
    import Product_Syntax
    import SwiftParser
    import SwiftSyntax
    import Testing

    extension Allocations {
        static let declaration: ProtocolDeclSyntax = Parser.parse(
            source: """
                protocol Shape {
                    associatedtype Unit
                    var area: Int { get }
                    func scaled(by factor: Int) -> Int
                }
                """
        ).statements.first!.item.as(ProtocolDeclSyntax.self)!
        static let name = "scaled"
        static let closure: TypeSyntax = {
            var parser = Parser("(@Sendable (Int) -> Int)")
            return TypeSyntax.parse(from: &parser)
        }()

        @Test
        func `Requirements.init(_:) by hand`() {
            Self.record("Algebra.Shape.Syntax.Requirements.init(_:)", expected: 168) {
                Benchmark.consume(Algebra.Shape.Syntax.Requirements(Self.declaration))
            }
        }

        @Test
        func `Requirements.escaping(_:) by hand`() {
            Self.record("Algebra.Shape.Syntax.Requirements.escaping(_:)", expected: 0) {
                Benchmark.consume(Algebra.Shape.Syntax.Requirements.escaping(Self.closure))
            }
        }

        @Test
        func `Requirements.associatedTypes by hand`() {
            let requirements = Algebra.Shape.Syntax.Requirements(Self.declaration)
            Self.record("Algebra.Shape.Syntax.Requirements.associatedTypes", expected: 1) {
                Benchmark.consume(requirements.associatedTypes)
            }
        }

        @Test
        func `Requirements.functions by hand`() {
            let requirements = Algebra.Shape.Syntax.Requirements(Self.declaration)
            Self.record("Algebra.Shape.Syntax.Requirements.functions", expected: 1) {
                Benchmark.consume(requirements.functions)
            }
        }

        @Test
        func `Requirements.properties by hand`() {
            let requirements = Algebra.Shape.Syntax.Requirements(Self.declaration)
            Self.record("Algebra.Shape.Syntax.Requirements.properties", expected: 1) {
                Benchmark.consume(requirements.properties)
            }
        }

        @Test
        func `Requirements.algebra by hand`() {
            let requirements = Algebra.Shape.Syntax.Requirements(Self.declaration)
            Self.record("Algebra.Shape.Syntax.Requirements.algebra", expected: 120) {
                do throws(Algebra.Shape.Failure) {
                    Benchmark.consume(try requirements.algebra)
                } catch {}
            }
        }

        @Test
        func `Requirements.storage(functions:unlabelled:) by hand`() {
            let requirements = Algebra.Shape.Syntax.Requirements(Self.declaration)
            Self.record("Algebra.Shape.Syntax.Requirements.storage(functions:unlabelled:)", expected: 202) {
                do throws(Algebra.Shape.Failure) {
                    Benchmark.consume(try requirements.storage(functions: .hidden, unlabelled: []))
                } catch {}
            }
        }

        @Test
        func `Requirements.storage(name:) by hand`() {
            Self.record("Algebra.Shape.Syntax.Requirements.storage(name:)", expected: 0) {
                Benchmark.consume(Algebra.Shape.Syntax.Requirements.storage(name: Self.name))
            }
        }
    }
#endif
