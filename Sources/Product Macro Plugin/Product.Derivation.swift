#if Macro
    import Operation_Syntax
    import Product_Syntax
    import SwiftSyntax
    import SwiftSyntaxBuilder
    import Algebra_Shape_Macro_Support

    extension Product {
        enum Derivation {
            static func peers(of analysis: Algebra.Shape.Syntax.Requirements) -> [DeclSyntax] {
                do throws(Algebra.Shape.Failure) {
                    return try derive(analysis)
                } catch {
                    return [DeclSyntax(stringLiteral: "#error(\(String(reflecting: String(describing: error))))")]
                }
            }

            private static func derive(_ analysis: Algebra.Shape.Syntax.Requirements) throws(Algebra.Shape.Failure) -> [DeclSyntax] {
                let protocolDeclaration = analysis.declaration
                let access = analysis.access.map { "\($0.name.text) " } ?? ""
                let semantic = protocolDeclaration.name.trimmedDescription
                let product = "Product"
                let functions = analysis.functionCoordinates
                let genericParameters = analysis.associatedTypeCoordinates.map { coordinate in
                    coordinate.constraint.map { "\(coordinate.name.text): \($0.trimmedDescription)" }
                        ?? coordinate.name.text
                }
                let genericClause =
                    genericParameters.isEmpty
                    ? ""
                    : "<\(genericParameters.joined(separator: ", "))>"

                let record = try analysis.storage(privateFunctions: true)
                let forwarding = functions.map { function in
                    let invocation = function.invocation.trimmedDescription.replacing(
                        "self._\(function.storage)",
                        with: "self.\(Algebra.Shape.Syntax.Requirements.storageName(function.storage))"
                    )
                    let statement = function.isVoid ? invocation : "return \(invocation)"
                    return """
                        \(access)func \(function.name.trimmedDescription)\(function.declaration.signature.trimmedDescription) {
                            \(statement)
                        }
                        """
                }

                let initializer: String
                do {
                    initializer = try record.initializer(access: access)
                } catch {
                    throw Algebra.Shape.Failure(converting: error)
                }
                let members = (record.declarations(access: access) + [initializer] + forwarding)
                    .joined(separator: "\n\n")
                return [
                    DeclSyntax(
                        stringLiteral: """
                            \(access)struct \(product)\(genericClause): \(semantic) {
                            \(members)
                            }
                            """
                    )
                ]
            }
        }
    }
#endif
