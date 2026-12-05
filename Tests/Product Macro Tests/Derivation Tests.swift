#if Macro
    import Algebra_Shape_Macro_Support
    import Operation_Syntax
    import Product_Syntax
    import SwiftParser
    import SwiftSyntax
    import Testing

    @testable import Product_Macro_Plugin

    enum `Derivation Tests` {}

    extension `Derivation Tests` {
        @Suite
        struct `Product Derivation Tests` {
            @Test
            func `protocol operations derive one product structure`() throws {
                let source = Parser.parse(
                    source: """
                        protocol Greeting {
                            func greet(_ name: String) -> String
                            func reset()
                        }
                        """
                )
                let protocolDeclaration = try #require(
                    source.statements.first?.item.as(ProtocolDeclSyntax.self)
                )
                let analysis = Algebra.Shape.Syntax.Requirements(protocolDeclaration)
                let declarations = Product.Derivation.peers(of: analysis)
                let product = try #require(declarations.first?.as(StructDeclSyntax.self))

                #expect(declarations.count == 1)
                #expect(analysis.diagnostics.isEmpty)
                #expect(product.name.text == "Product")
                #expect(product.memberBlock.members.count == 5)
            }

            @Test
            func `empty protocol derives an empty product`() throws {
                let source = Parser.parse(source: "protocol Empty {}")
                let protocolDeclaration = try #require(
                    source.statements.first?.item.as(ProtocolDeclSyntax.self)
                )
                let analysis = Algebra.Shape.Syntax.Requirements(protocolDeclaration)
                let declarations = Product.Derivation.peers(of: analysis)
                let product = try #require(declarations.first?.as(StructDeclSyntax.self))

                #expect(product.name.text == "Product")
                #expect(analysis.diagnostics.isEmpty)
                #expect(product.memberBlock.members.count == 1)
            }

            @Test
            func `analysis records ordered coordinates and parameter conventions once`() throws {
                let source = Parser.parse(
                    source: """
                        protocol Transform {
                            associatedtype Input: ~Copyable
                            func transform(
                                _ input: borrowing Input,
                                into output: consuming Output
                            ) -> Result
                            var result: Result { get }
                        }
                        """
                )
                let protocolDeclaration = try #require(
                    source.statements.first?.item.as(ProtocolDeclSyntax.self)
                )
                let analysis = Algebra.Shape.Syntax.Requirements(protocolDeclaration)
                let function = try #require(analysis.functionCoordinates.first)

                #expect(analysis.diagnostics.isEmpty)
                #expect(analysis.coordinates.count == 3)
                #expect(analysis.associatedTypeCoordinates.map(\.name.text) == ["Input"])
                #expect(analysis.propertyCoordinates.map(\.name.text) == ["result"])
                #expect(function.name.text == "transform")
                #expect(function.parameters.map(\.name.text) == ["input", "output"])
                #expect(
                    function.parameters.map(\.declaration.type.trimmedDescription) == [
                        "borrowing Input",
                        "consuming Output",
                    ]
                )
                #expect(
                    function.parameters.map(\.type.trimmedDescription) == [
                        "Input",
                        "Output",
                    ]
                )
                #expect(function.parameters.map(\.transfers) == [false, true])
                #expect(
                    function.closure.trimmedDescription
                        == "(borrowing Input, consuming Output) -> Result"
                )
                #expect(function.output.trimmedDescription == "Result")
                #expect(
                    function.invocation.trimmedDescription
                        == "(self._transform)(input, output)"
                )
            }
        }
    }
#endif
