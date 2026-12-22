#if Macro
    import Operation_Syntax
    import Product_Syntax
    import SwiftSyntax
    import SwiftSyntaxBuilder
    import Algebra_Shape_Syntax

    extension Product {
        enum Derivation {}
    }

    extension Product.Derivation {
        static func peers(of analysis: Algebra.Shape.Syntax.Requirements, inheriting context: String = "") -> [DeclSyntax] {
            do throws(Algebra.Shape.Failure) {
                return try derive(analysis, inheriting: context)
            } catch {
                return [DeclSyntax(stringLiteral: "#error(\(String(reflecting: String(describing: error))))")]
            }
        }

        private static func derive(_ analysis: Algebra.Shape.Syntax.Requirements, inheriting context: String) throws(Algebra.Shape.Failure) -> [DeclSyntax] {
            let protocolDeclaration = analysis.declaration
            let stated = analysis.access.map { "\($0.name.text) " }
            let access = stated ?? context
            let semantic = protocolDeclaration.name.trimmedDescription
            let product = "Product"
            let functions = analysis.functions
            let genericParameters = analysis.associatedTypes.map { coordinate in
                coordinate.constraint.map { "\(coordinate.name.text): \($0.trimmedDescription)" }
                    ?? coordinate.name.text
            }
            let genericClause =
                genericParameters.isEmpty
                ? ""
                : "<\(genericParameters.joined(separator: ", "))>"

            let record = try analysis.storage(functions: .hidden)
            let forwarding = functions.map { function in
                let shadowed = function.parameters.contains { $0.name.text.filter { $0 != "`" } == "self" }
                let invocation = function.invocation.trimmedDescription.replacing(
                    "self._\(function.storage)",
                    with: (shadowed ? "" : "self.") + Algebra.Shape.Syntax.Requirements.storage(name: function.storage)
                )
                let statement = function.isVoid ? invocation : "return \(invocation)"
                return """
                    \(access)func \(function.name.trimmedDescription)\(function.declaration.signature.trimmedDescription) {
                        \(statement)
                    }
                    """
            }

            let initializer = try record.initializer(access: access)
            let members = (record.declarations(access: access) + [initializer] + forwarding)
                .joined(separator: "\n\n")
            return [
                DeclSyntax(
                    stringLiteral: """
                        \(stated ?? "")struct \(product)\(genericClause): \(semantic) {
                        \(members)
                        }
                        """
                )
            ]
        }
    }
#endif
