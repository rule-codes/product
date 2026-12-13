#if (os(macOS) || os(Linux)) && !DEBUG
    import Algebra_Shape_Macro_Support
    import Benchmark
    import Product_Syntax
    import SwiftParser
    import SwiftSyntax
    import Testing

    extension Allocations {
        // WHY: set once and never mutated; the optimizer cannot fold the counted call.
        nonisolated(unsafe) static let declaration: ProtocolDeclSyntax = Parser.parse(
            source: """
                protocol Shape {
                    associatedtype Unit
                    var area: Int { get }
                    func scaled(by factor: Int) -> Int
                }
                """
        ).statements.first!.item.as(ProtocolDeclSyntax.self)!
        // WHY: set once and never mutated; the optimizer cannot fold the counted call.
        nonisolated(unsafe) static let requirements = Algebra.Shape.Syntax.Requirements(Self.declaration)
        // WHY: set once and never mutated; the optimizer cannot fold the counted call.
        nonisolated(unsafe) static let name = "scaled"

        @Test
        func `Requirements.init(_:) by hand`() {
            Self.record("Algebra.Shape.Syntax.Requirements.init(_:)", expected: 168) {
                Benchmark.consume(Algebra.Shape.Syntax.Requirements(Self.declaration))
            }
        }

        @Test
        func `Requirements.associatedTypes by hand`() {
            Self.record("Algebra.Shape.Syntax.Requirements.associatedTypes", expected: 1) {
                Benchmark.consume(Self.requirements.associatedTypes)
            }
        }

        @Test
        func `Requirements.functions by hand`() {
            Self.record("Algebra.Shape.Syntax.Requirements.functions", expected: 1) {
                Benchmark.consume(Self.requirements.functions)
            }
        }

        @Test
        func `Requirements.properties by hand`() {
            Self.record("Algebra.Shape.Syntax.Requirements.properties", expected: 1) {
                Benchmark.consume(Self.requirements.properties)
            }
        }

        @Test
        func `Requirements.algebra by hand`() {
            Self.record("Algebra.Shape.Syntax.Requirements.algebra", expected: 120) {
                do throws(Algebra.Shape.Failure) {
                    Benchmark.consume(try Self.requirements.algebra)
                } catch {}
            }
        }

        @Test
        func `Requirements.storage(functions:unlabelled:) by hand`() {
            Self.record("Algebra.Shape.Syntax.Requirements.storage(functions:unlabelled:)", expected: 202) {
                do throws(Algebra.Shape.Failure) {
                    Benchmark.consume(try Self.requirements.storage(functions: .hidden, unlabelled: []))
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
