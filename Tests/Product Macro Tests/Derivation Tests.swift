#if Macro
    import Algebra_Shape_Syntax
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
            func `a property requirement is a mutable coordinate of the product`() throws {
                let source = Parser.parse(source: "protocol Named { var name: String { get } }")
                let protocolDeclaration = try #require(
                    source.statements.first?.item.as(ProtocolDeclSyntax.self)
                )
                let analysis = Algebra.Shape.Syntax.Requirements(protocolDeclaration)
                let record = try analysis.storage()

                #expect(try analysis.algebra.fields.map(\.name) == ["name"])
                #expect(record.fields.map(\.type) == ["String"])
                #expect(record.fields.map(\.mutable) == [true])
            }

            @Test
            func `two properties of one name have no product shape`() throws {
                let source = Parser.parse(source: "protocol Named { var name: String { get }\n var name: Int { get } }")
                let protocolDeclaration = try #require(
                    source.statements.first?.item.as(ProtocolDeclSyntax.self)
                )
                let analysis = Algebra.Shape.Syntax.Requirements(protocolDeclaration)

                #expect(throws: Algebra.Shape.Failure.self) { try analysis.algebra }
            }

            @Test
            func `an error that is not a shape failure becomes one that describes it`() {
                struct Broken: Swift.Error, CustomStringConvertible { let description = "broken" }
                let converted = Algebra.Shape.Failure(converting: Broken())

                #expect(String(describing: converted).contains("broken"))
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
                let function = try #require(analysis.functions.first)

                #expect(analysis.diagnostics.isEmpty)
                #expect(analysis.coordinates.count == 3)
                #expect(analysis.associatedTypes.map(\.name.text) == ["Input"])
                #expect(analysis.properties.map(\.name.text) == ["result"])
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
