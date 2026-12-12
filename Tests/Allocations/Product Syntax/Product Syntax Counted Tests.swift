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
        func `Requirements.associatedTypeCoordinates by hand`() {
            Self.record("Algebra.Shape.Syntax.Requirements.associatedTypeCoordinates", expected: 1) {
                Benchmark.consume(Self.requirements.associatedTypeCoordinates)
            }
        }

        @Test
        func `Requirements.functionCoordinates by hand`() {
            Self.record("Algebra.Shape.Syntax.Requirements.functionCoordinates", expected: 1) {
                Benchmark.consume(Self.requirements.functionCoordinates)
            }
        }

        @Test
        func `Requirements.propertyCoordinates by hand`() {
            Self.record("Algebra.Shape.Syntax.Requirements.propertyCoordinates", expected: 1) {
                Benchmark.consume(Self.requirements.propertyCoordinates)
            }
        }

        @Test
        func `Requirements.algebra by hand`() {
            Self.record("Algebra.Shape.Syntax.Requirements.algebra", expected: 120) {
                Benchmark.consume(try? Self.requirements.algebra)
            }
        }

        @Test
        func `Requirements.storage(privateFunctions:unlabelled:) by hand`() {
            Self.record("Algebra.Shape.Syntax.Requirements.storage(privateFunctions:unlabelled:)", expected: 202) {
                Benchmark.consume(try? Self.requirements.storage(privateFunctions: true, unlabelled: []))
            }
        }

        @Test
        func `Requirements.storageName(_:) by hand`() {
            Self.record("Algebra.Shape.Syntax.Requirements.storageName(_:)", expected: 0) {
                Benchmark.consume(Algebra.Shape.Syntax.Requirements.storageName(Self.name))
            }
        }
    }
#endif
