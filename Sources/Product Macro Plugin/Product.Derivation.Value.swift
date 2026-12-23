#if Macro
    import Algebra_Shape_Syntax
    import SwiftSyntax
    import SwiftSyntaxBuilder

    extension Product.Derivation {
        enum Value {}
    }

    extension Product.Derivation.Value {
        static func memberwise(_ declaration: some DeclGroupSyntax, context: [Syntax] = []) throws(Algebra.Shape.Failure) -> [DeclSyntax] {
            let storage = try Storage(declaration, context: context)
            let parameters = storage.fields.filter(storage.isParameter)
            let record = try Algebra.Shape.Syntax.Record(
                storage.fields.map { field in
                    let parameter = storage.parameter(field)
                    return .init(
                        field.name,
                        type: field.type.trimmedDescription,
                        argument: parameter.argument,
                        initial: parameter.initial,
                        mutable: field.isMutable || storage.isParameter(field)
                    )
                }
            )
            let access = parameters.map { storage.visibility(of: $0, setter: true) }.reduce(storage.access, min)
            return [DeclSyntax(stringLiteral: try record.initializer(access: access.keyword, parameters: parameters.map(\.name)))]
        }

        static func draft(
            _ declaration: some DeclGroupSyntax,
            excluding excluded: [String],
            context: [Syntax] = []
        ) throws(Algebra.Shape.Failure) -> [DeclSyntax] {
            let storage = try Storage(declaration, context: context)
            let names = storage.fields.map { Storage.bare($0.name) }
            let excluded = excluded.map(Storage.bare)
            guard Set(excluded).count == excluded.count, Set(excluded).isSubset(of: Set(names)) else {
                throw Algebra.Shape.Failure("Draft exclusions must name distinct stored properties.")
            }
            guard !names.contains(where: { ["Draft", "draft"].contains($0) }) else {
                throw Algebra.Shape.Failure("Draft owns the draft projection and nested Draft type.")
            }
            func isExcluded(_ field: Algebra.Shape.Syntax.Properties.Field) -> Bool { excluded.contains(Storage.bare(field.name)) }
            let selected = storage.fields.filter { !isExcluded($0) }
            guard let first = selected.first, selected.allSatisfy(\.isMutable) else {
                throw Algebra.Shape.Failure("A writable draft must select at least one field, all mutable.")
            }
            try refuseNoncopyable(selected, of: storage.structure)

            let readable = selected.map { storage.visibility(of: $0, setter: false) }.reduce(storage.access, min)
            let writable = selected.map { storage.visibility(of: $0, setter: true) }.reduce(readable, min)
            let setter = writable < readable ? (writable == .internal ? "internal(set) " : "\(writable.keyword.dropLast())(set) ") : ""
            func outer(_ node: some SyntaxProtocol) -> String {
                node.trimmed.tokens(viewMode: .sourceAccurate).map { token in
                    let spelled = token.tokenKind == .keyword(.Self) ? storage.structure.name.text : token.text
                    return token.leadingTrivia.description + spelled + token.trailingTrivia.description
                }.joined()
            }
            let properties = selected.map { field in
                "\(readable.keyword)var \(field.name): \(outer(field.type))" + (field.initial.map { " = \(outer($0))" } ?? "")
            }

            var parameters: [String] = []
            var assignments: [String] = []
            var initializer = readable
            for field in storage.fields {
                if Storage.bare(field.name) == Storage.bare(first.name) { parameters.append("_ draft: Draft") }
                guard storage.isParameter(field) else { continue }
                initializer = min(initializer, storage.visibility(of: field, setter: true))
                guard isExcluded(field) else {
                    assignments.append("self.\(field.name) = draft.\(field.name)")
                    continue
                }
                let binding = Storage.bare(field.name) == "self" ? "self_" : field.name
                let parameter = storage.parameter(field)
                let label = binding == field.name ? field.name : "\(field.name) \(binding)"
                parameters.append("\(label): \(parameter.argument)" + (parameter.initial.map { " = \($0)" } ?? ""))
                assignments.append("self.\(field.name) = \(binding)")
            }
            return [
                DeclSyntax(
                    stringLiteral: """
                        @Memberwise
                        \(readable.keyword)struct Draft {
                            \(properties.joined(separator: "\n"))
                        }
                        """
                ),
                DeclSyntax(
                    stringLiteral: """
                        \(readable.keyword)\(setter)var draft: Draft {
                            get { Draft(\(selected.map { "\($0.name): self.\($0.name)" }.joined(separator: ", "))) }
                            set { \(selected.map { "self.\($0.name) = newValue.\($0.name)" }.joined(separator: "\n")) }
                        }
                        """
                ),
                DeclSyntax(
                    stringLiteral: """
                        \(initializer.keyword)init(\(parameters.joined(separator: ", "))) {
                            \(assignments.joined(separator: "\n"))
                        }
                        """
                ),
            ]
        }

        private static func refuseNoncopyable(
            _ fields: [Algebra.Shape.Syntax.Properties.Field],
            of structure: StructDeclSyntax
        ) throws(Algebra.Shape.Failure) {
            let noncopyable = Set(
                structure.genericParameterClause?.parameters.filter { $0.inheritedType?.trimmedDescription.contains("~Copyable") == true }
                    .map(\.name.text) ?? []
            )
            for field in fields where field.type.tokens(viewMode: .sourceAccurate).contains(where: { noncopyable.contains($0.text) }) {
                throw Algebra.Shape.Failure("A draft copies its fields, and `\(field.name)` may be noncopyable; exclude it.")
            }
        }
    }
#endif
