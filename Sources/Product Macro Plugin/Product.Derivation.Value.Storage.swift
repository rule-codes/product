#if Macro
    import Algebra_Shape_Syntax
    import Product_Syntax
    import SwiftSyntax

    extension Product.Derivation.Value {
        struct Storage {
            let structure: StructDeclSyntax
            let fields: [Algebra.Shape.Syntax.Properties.Field]
            let access: Product.Derivation.Access
            private let members: [String: Product.Derivation.Access]
            private let noncopyable: Bool

            init(_ declaration: some DeclGroupSyntax, context: [Syntax]) throws(Algebra.Shape.Failure) {
                guard let structure = declaration.as(StructDeclSyntax.self) else {
                    throw Algebra.Shape.Failure("Value-product derivations require a struct.")
                }
                let properties = Algebra.Shape.Syntax.Properties(structure)
                guard properties.diagnostics.isEmpty else {
                    throw Algebra.Shape.Failure(properties.diagnostics.joined(separator: "; "))
                }
                self.structure = structure
                fields = properties.fields
                access = Product.Derivation.Access(structure.modifiers) ?? Product.Derivation.Access(extension: context) ?? .internal
                noncopyable =
                    structure.inheritanceClause?.inheritedTypes.contains { inherited in
                        inherited.type.as(SuppressedTypeSyntax.self)?.type.trimmedDescription.hasSuffix("Copyable") == true
                    } ?? false
                var members: [String: Product.Derivation.Access] = [:]
                for member in structure.memberBlock.members {
                    if let variable = member.decl.as(VariableDeclSyntax.self) {
                        guard variable.modifiers.contains(where: { $0.name.text == "static" }) else { continue }
                        for binding in variable.bindings {
                            members[binding.pattern.trimmedDescription] = Product.Derivation.Access(variable.modifiers) ?? .internal
                        }
                    } else if !member.decl.is(FunctionDeclSyntax.self), let named = member.decl.asProtocol((any NamedDeclSyntax).self),
                        let modified = member.decl.asProtocol((any WithModifiersSyntax).self)
                    {
                        members[named.name.text] = Product.Derivation.Access(modified.modifiers) ?? .internal
                    }
                }
                self.members = members
                for field in fields where Self.isOpaque(field.type) && isParameter(field) {
                    throw Algebra.Shape.Failure(
                        "Stored property `\(field.name)` is declared `some`, which an initializer parameter cannot be; spell its type."
                    )
                }
            }
        }
    }

    extension Product.Derivation.Value.Storage {
        static func bare(_ name: String) -> String { name.filter { $0 != "`" } }

        private func isSettledByWrapper(_ field: Algebra.Shape.Syntax.Properties.Field) -> Bool {
            field.initial == nil
                && field.declaration.attributes.contains { element in
                    guard element.as(AttributeSyntax.self)?.attributeName.trimmedDescription != "Default",
                        case .argumentList(let arguments) = element.as(AttributeSyntax.self)?.arguments, !arguments.isEmpty
                    else { return false }
                    return arguments.allSatisfy { argument in
                        argument.expression.is(KeyPathExprSyntax.self)
                            || argument.label == nil && argument.expression.as(MemberAccessExprSyntax.self)?.declName.baseName.tokenKind == .keyword(.self)
                    }
                }
        }

        private static func stated(_ field: Algebra.Shape.Syntax.Properties.Field) -> ExprSyntax? {
            for element in field.declaration.attributes {
                guard let attribute = element.as(AttributeSyntax.self), attribute.attributeName.trimmedDescription == "Default",
                    case .argumentList(let arguments) = attribute.arguments
                else { continue }
                return arguments.first?.expression
            }
            return nil
        }

        func isParameter(_ field: Algebra.Shape.Syntax.Properties.Field) -> Bool {
            (field.isMutable || field.initial == nil) && !isSettledByWrapper(field)
        }

        func visibility(of field: Algebra.Shape.Syntax.Properties.Field, setter: Bool) -> Product.Derivation.Access {
            let modifiers = field.declaration.modifiers
            let getter = Product.Derivation.Access(modifiers) ?? .internal
            let stated = setter ? Product.Derivation.Access(modifiers, setter: true) ?? getter : getter
            return min(stated, referenced(by: field))
        }

        private func referenced(by field: Algebra.Shape.Syntax.Properties.Field) -> Product.Derivation.Access {
            var names = field.type.tokens(viewMode: .sourceAccurate).map(\.text)
            names += field.initial?.tokens(viewMode: .sourceAccurate).map(\.text) ?? []
            names += Self.stated(field)?.tokens(viewMode: .sourceAccurate).map(\.text) ?? []
            return names.compactMap { members[$0] }.min() ?? .public
        }

        func parameter(_ field: Algebra.Shape.Syntax.Properties.Field) -> (argument: String, initial: String?) {
            let escaping = Algebra.Shape.Syntax.Requirements.escaping(field.type)
            let ownership = noncopyable && escaping.isEmpty ? "consuming " : ""
            let optional = field.type.is(OptionalTypeSyntax.self) || field.type.is(ImplicitlyUnwrappedOptionalTypeSyntax.self)
            return (
                ownership + escaping + field.type.trimmedDescription,
                (field.initial ?? Self.stated(field))?.trimmedDescription
                    ?? (optional && field.isMutable && field.declaration.attributes.isEmpty ? "nil" : nil)
            )
        }

        private static func isOpaque(_ type: TypeSyntax) -> Bool {
            type.tokens(viewMode: .sourceAccurate).contains { $0.tokenKind == .keyword(.some) }
        }
    }
#endif
