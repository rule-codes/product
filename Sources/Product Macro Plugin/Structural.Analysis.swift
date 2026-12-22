#if Macro
    import SwiftSyntax
    import Algebra_Shape_Syntax

    extension Structural {
        struct Analysis {
            let type: TypeSyntax
            let access: String
            let parameters: [String]
            let noncopyableParameters: [String]
            let nonescapableParameters: [String]
            let cases: [Case]
            let suppressesCopyable: Bool

            init(_ declaration: some DeclGroupSyntax, type: some TypeSyntaxProtocol) throws(Algebra.Shape.Failure) {
                guard let enumeration = declaration.as(EnumDeclSyntax.self) else {
                    throw Algebra.Shape.Failure("_Structural requires a generated generic noncopyable sum.")
                }
                guard !Algebra.Shape.Syntax.Recursion.hasConditionalCases(enumeration) else {
                    throw Algebra.Shape.Failure("_Structural does not support enum cases inside `#if`.")
                }
                self.type = TypeSyntax(type.trimmed)
                access = Algebra.Shape.Syntax.Recursion.access(of: enumeration)
                let generics = enumeration.genericParameterClause?.parameters.map { $0 } ?? []
                parameters = generics.map(\.name.text)
                let constraints =
                    enumeration.genericWhereClause?.requirements.compactMap { $0.requirement.as(ConformanceRequirementSyntax.self) } ?? []
                func suppressing(_ capability: String) -> [String] {
                    let constrained = Set(constraints.filter { Self.suppresses($0.rightType, capability) }.map(\.leftType.trimmedDescription))
                    return generics.filter { generic in
                        generic.inheritedType.map { Self.suppresses($0, capability) } == true || constrained.contains(generic.name.text)
                    }.map(\.name.text)
                }
                noncopyableParameters = suppressing("Copyable")
                nonescapableParameters = suppressing("Escapable")
                suppressesCopyable =
                    enumeration.inheritanceClause?.inheritedTypes.contains { Self.suppresses($0.type, "Copyable") } ?? false
                cases = Algebra.Shape.Syntax.Recursion.elements(of: enumeration).map {
                    Case(name: $0.name.text, payloads: Algebra.Shape.Syntax.Recursion.parameters(of: $0).map(\.type))
                }
                for payload in cases.flatMap(\.payloads).flatMap({ Self.coordinates(name: "", type: $0) }) {
                    guard !mentionsParameter(payload.type) || isParameter(payload.type) else {
                        throw Algebra.Shape.Failure(
                            "_Structural cannot state the capabilities of the payload `\(payload.type.trimmedDescription)`; a generic payload is a parameter, its member type, or a tuple of those."
                        )
                    }
                }
            }
        }
    }

    extension Structural.Analysis {
        private static func suppresses(_ type: TypeSyntax, _ capability: String) -> Bool {
            if let composition = type.as(CompositionTypeSyntax.self) {
                return composition.elements.contains { suppresses($0.type, capability) }
            }
            guard let suppressed = type.as(SuppressedTypeSyntax.self) else { return false }
            return [capability, "Swift.\(capability)", "Swift::\(capability)"].contains(suppressed.type.trimmedDescription)
        }

        static func coordinates(name: String, type: TypeSyntax) -> [(name: String, type: TypeSyntax)] {
            guard let tuple = type.as(TupleTypeSyntax.self) else { return [(name, type.trimmed)] }
            if tuple.elements.count == 1, let only = tuple.elements.first, only.firstName == nil {
                return coordinates(name: name, type: only.type)
            }
            return tuple.elements.enumerated().flatMap { coordinates(name: "\(name).\($0.offset)", type: $0.element.type) }
        }

        private func mentionsParameter(_ type: TypeSyntax) -> Bool {
            type.tokens(viewMode: .sourceAccurate).contains { parameters.contains($0.text) }
        }

        private func isParameter(_ type: TypeSyntax) -> Bool {
            if let member = type.as(MemberTypeSyntax.self) { return isParameter(member.baseType) }
            guard let identifier = type.as(IdentifierTypeSyntax.self) else { return false }
            return identifier.genericArgumentClause == nil && parameters.contains(identifier.name.text)
        }

        var dependentTypes: [String] {
            let types = cases.flatMap(\.payloads).flatMap { Self.coordinates(name: "", type: $0) }.map(\.type)
            return Set(types.filter(mentionsParameter).map(\.trimmedDescription)).sorted()
        }

        var canRestoreCopyable: Bool {
            !Set(dependentTypes).isDisjoint(with: noncopyableParameters)
        }

        func requirements(for capability: String) -> String {
            let dependent = dependentTypes
            var predicates = dependent.map { "\($0): \(capability)" }
            let restores = ["Copyable", "Swift::Copyable", "Swift::Equatable", "Swift::Hashable"].contains(capability)
            for parameter in noncopyableParameters where !(restores && dependent.contains(parameter)) {
                predicates.append("\(parameter): ~Swift::Copyable")
            }
            predicates += nonescapableParameters.map { "\($0): ~Swift::Escapable" }
            return predicates.isEmpty ? "" : " where " + predicates.joined(separator: ", ")
        }
    }
#endif
