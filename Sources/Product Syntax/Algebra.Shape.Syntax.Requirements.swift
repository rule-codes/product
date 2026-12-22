#if Syntax
    public import Algebra_Shape_Syntax
    public import Operation_Syntax
    public import SwiftSyntax

    extension Algebra.Shape.Syntax {
        // UNFROZEN: a protocol reading that gains fields as the product macro grows.
        public struct Requirements {
            public let declaration: ProtocolDeclSyntax
            public let access: DeclModifierSyntax?
            public let coordinates: [Coordinate]
            public let diagnostics: [String]

            public init(_ declaration: ProtocolDeclSyntax) {
                self.declaration = declaration
                access = Self.access(of: declaration)
                var coordinates: [Coordinate] = []
                var diagnostics: [String] = []
                var names: Set<String> = []
                let associated = declaration.memberBlock.members.compactMap { $0.decl.as(AssociatedTypeDeclSyntax.self) }
                let associatedNames = Set(associated.map(\.name.text))
                let noncopyable = Set(associated.filter(Self.suppressesCopyable).map(\.name.text))

                if declaration.genericWhereClause != nil {
                    diagnostics.append("a `where` clause on the protocol cannot be preserved by the product")
                }
                if Algebra.Shape.Syntax.Conformance.contains("AnyObject", in: declaration)
                    || declaration.inheritanceClause?.inheritedTypes.contains(where: { $0.type.is(ClassRestrictionTypeSyntax.self) }) == true
                {
                    diagnostics.append("a class-bound protocol cannot be adopted by the product, which is a struct")
                }

                for member in declaration.memberBlock.members {
                    if let function = member.decl.as(FunctionDeclSyntax.self) {
                        let coordinate = Operation.Signature(function)
                        Self.validate(
                            function,
                            fullName: coordinate.selector,
                            parameters: coordinate.parameters,
                            isRethrowing: coordinate.isRethrowing,
                            associated: associatedNames,
                            names: &names,
                            reasons: &diagnostics
                        )
                        coordinates.append(.function(coordinate))
                    } else if let variable = member.decl.as(VariableDeclSyntax.self) {
                        if let property = Self.property(
                            variable,
                            noncopyable: noncopyable,
                            names: &names,
                            reasons: &diagnostics
                        ) {
                            coordinates.append(.property(property))
                        }
                    } else if let associated = member.decl.as(AssociatedTypeDeclSyntax.self) {
                        Self.validate(
                            associated,
                            names: &names,
                            reasons: &diagnostics
                        )
                        coordinates.append(
                            .associatedType(Self.associatedType(associated))
                        )
                    } else {
                        diagnostics.append(
                            "`\(member.decl.trimmedDescription)` is not an operation or getter-only product coordinate"
                        )
                    }
                }

                let overloaded = Set(
                    Dictionary(
                        grouping: coordinates.compactMap { coordinate -> String? in
                            guard case .function(let function) = coordinate else { return nil }
                            return function.name.text
                        },
                        by: { $0 }
                    ).filter { $0.value.count > 1 }.keys
                )
                let properties = Set(
                    coordinates.compactMap { coordinate -> String? in
                        guard case .property(let property) = coordinate else { return nil }
                        return property.name.text
                    }
                )
                var taken = properties
                self.coordinates = coordinates.map { coordinate in
                    guard case .function(var function) = coordinate else { return coordinate }
                    let name = function.name.text
                    var storage = overloaded.contains(name) || properties.contains(name) ? function.mangled : name
                    while properties.contains(storage) || (storage != name && taken.contains(storage)) { storage += "_" }
                    taken.insert(storage)
                    function.storage = storage
                    return .function(function)
                }
                self.diagnostics = diagnostics
            }

        }
    }

    extension Algebra.Shape.Syntax.Requirements {
        public var algebra: Algebra.Shape.Record {
            get throws(Algebra.Shape.Failure) {
                try Algebra.Shape.Record(
                    functions.map { .init($0.storage, $0.algebra.implementation) }
                        + properties.map { .init($0.name.text, Algebra.Shape.Syntax.Expression($0.type, parameters: []).algebra) }
                )
            }
        }

        public static func storage(name: String) -> String { "`_" + name.filter { $0 != "`" } + "`" }

        public func storage(functions visibility: Visibility = .exposed, unlabelled: Set<String> = []) throws(Algebra.Shape.Failure) -> Algebra.Shape.Syntax.Record {
            let algebra = try self.algebra
            do {
                return try Algebra.Shape.Syntax.Record(algebra) { coordinate throws(Algebra.Shape.Failure) in
                    if let function = functions.first(where: { $0.storage == coordinate.name }) {
                        let type = (Algebra.Shape.Syntax.Conformance.contains("Sendable", in: declaration) ? "@Sendable " : "") + function.closure.trimmedDescription
                        return .init(
                            visibility == .hidden ? Self.storage(name: coordinate.name) : coordinate.name,
                            type: type,
                            label: unlabelled.contains(coordinate.name) ? "_" : coordinate.name,
                            binding: coordinate.name,
                            argument: "@escaping " + type,
                            mutable: false,
                            access: visibility == .hidden ? "private " : nil
                        )
                    }
                    guard let property = properties.first(where: { $0.name.text == coordinate.name }) else {
                        throw Algebra.Shape.Failure("missing Swift representation for product coordinate")
                    }
                    let type = property.type.trimmedDescription
                    return .init(coordinate.name, type: type, argument: Self.escaping(property.type) + type, mutable: true)
                }
            } catch {
                throw Algebra.Shape.Failure(converting: error)
            }
        }

        package static func escaping(_ type: TypeSyntax) -> String {
            isFunction(type) ? "@escaping " : ""
        }

        private static func isFunction(_ type: TypeSyntax) -> Bool {
            if let attributed = type.as(AttributedTypeSyntax.self) { return isFunction(attributed.baseType) }
            if let tuple = type.as(TupleTypeSyntax.self), tuple.elements.count == 1, let only = tuple.elements.first,
                only.firstName == nil
            {
                return isFunction(only.type)
            }
            return type.is(FunctionTypeSyntax.self)
        }
    }

    extension Algebra.Shape.Syntax.Requirements {
        public var functions: [Operation.Signature] {
            coordinates.compactMap { coordinate in
                guard case .function(let function) = coordinate else { return nil }
                return function
            }
        }

        public var associatedTypes: [Associated] {
            coordinates.compactMap { coordinate in
                guard case .associatedType(let associatedType) = coordinate else { return nil }
                return associatedType
            }
        }

        public var properties: [Property] {
            coordinates.compactMap { coordinate in
                guard case .property(let property) = coordinate else { return nil }
                return property
            }
        }
    }

    extension Algebra.Shape.Syntax.Requirements {
        private static func access(
            of declaration: ProtocolDeclSyntax
        ) -> DeclModifierSyntax? {
            for modifier in declaration.modifiers {
                switch modifier.name.tokenKind {
                case .keyword(.public), .keyword(.package), .keyword(.fileprivate):
                    return modifier

                case .keyword(.private):
                    return DeclModifierSyntax(name: .keyword(.fileprivate))

                default:
                    continue
                }
            }
            return nil
        }

        private static func validate(
            _ associated: AssociatedTypeDeclSyntax,
            names: inout Set<String>,
            reasons: inout [String]
        ) {
            let name = associated.name.text
            if !names.insert(name).inserted {
                reasons.append("`\(name)` duplicates another product coordinate")
            }
            if !associated.attributes.isEmpty || !associated.modifiers.isEmpty {
                reasons.append("`\(name)` has attributes or modifiers that are not plain product structure")
            }
            if associated.initializer != nil || associated.genericWhereClause != nil {
                reasons.append("`\(name)` has a default or where clause that the product family cannot preserve")
            }
        }

        private static func validate(
            _ function: FunctionDeclSyntax,
            fullName: String,
            parameters: [Operation.Signature.Parameter],
            isRethrowing: Bool,
            associated: Set<String>,
            names: inout Set<String>,
            reasons: inout [String]
        ) {
            let name = function.name.trimmedDescription
            guard case .identifier = function.name.tokenKind else {
                reasons.append("`\(name)` is an operator requirement")
                return
            }
            if !names.insert(fullName).inserted {
                reasons.append("`\(fullName)` duplicates another product coordinate")
            }
            if !function.attributes.isEmpty {
                reasons.append("`\(name)` has attributes whose effects cannot be represented by the product field")
            }
            if !function.modifiers.isEmpty {
                reasons.append("`\(name)` has receiver or type modifiers whose effects cannot be represented by the product field")
            }
            if function.genericParameterClause != nil || function.genericWhereClause != nil {
                reasons.append("`\(name)` is generic; stored operation fields cannot be generic")
            }
            if isRethrowing {
                reasons.append("`\(name)` is rethrowing; stored function values cannot express rethrows")
            }
            if function.tokens(viewMode: .sourceAccurate).contains(where: {
                $0.tokenKind == .keyword(.Self) && !namesAssociatedType($0, associated)
            }) {
                reasons.append("`\(name)` refers to Self, which would change meaning on the generated product")
            }

            for parameter in parameters {
                let declaration = parameter.declaration
                let local = declaration.secondName ?? declaration.firstName
                if local.tokenKind == .wildcard {
                    reasons.append("`\(name)` has an unnamed parameter that cannot be forwarded")
                }
                if !declaration.attributes.isEmpty || !declaration.modifiers.isEmpty {
                    reasons.append("`\(name)` has a parameter convention whose effects cannot yet be represented")
                }
                if case .unsupported = parameter.convention {
                    reasons.append("`\(name)` has an unsupported parameter type specifier")
                }
                if declaration.ellipsis != nil {
                    reasons.append("`\(name)` has a variadic parameter; stored function values cannot be variadic")
                }
                if contains(declaration.type, where: { $0.as(AttributeSyntax.self)?.attributeName.trimmedDescription == "autoclosure" }) {
                    reasons.append("`\(name)` has an `@autoclosure` parameter, which forwarding cannot pass on unevaluated")
                }
                if contains(declaration.type, where: { $0.as(SomeOrAnyTypeSyntax.self)?.someOrAnySpecifier.tokenKind == .keyword(.some) }) {
                    reasons.append("`\(name)` has a `some` parameter; stored function values cannot be generic")
                }
                if declaration.defaultValue != nil {
                    reasons.append("`\(name)` has a default argument that would be lost by the product field")
                }
            }
        }

        private static func property(
            _ variable: VariableDeclSyntax,
            noncopyable: Set<String>,
            names: inout Set<String>,
            reasons: inout [String]
        ) -> Property? {
            guard
                variable.bindingSpecifier.tokenKind == .keyword(.var),
                variable.bindings.count == 1,
                let binding = variable.bindings.first,
                let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier,
                let type = binding.typeAnnotation?.type,
                isGetterOnly(binding)
            else {
                reasons.append("`\(variable.trimmedDescription)` is not a getter-only property requirement")
                return nil
            }
            if !variable.attributes.isEmpty || !variable.modifiers.isEmpty {
                reasons.append("`\(name.text)` has attributes or modifiers that are not plain product structure")
            }
            if !names.insert(name.text).inserted {
                reasons.append("`\(name.text)` duplicates another product coordinate")
            }
            if stores(type, any: ["Self"], directly: true) {
                reasons.append("`\(name.text)` is `Self`, which the product cannot store in itself")
            }
            if stores(type, any: noncopyable, directly: false) {
                reasons.append("`\(name.text)` has a noncopyable type, which the copyable product cannot store")
            }
            return Property(declaration: variable, name: name, type: type)
        }

        private static func associatedType(
            _ declaration: AssociatedTypeDeclSyntax
        ) -> Associated {
            let inherited = declaration.inheritanceClause?.inheritedTypes.map(\.type.trimmed) ?? []
            return Associated(
                declaration: declaration,
                name: declaration.name,
                constraint: inherited.count > 1
                    ? TypeSyntax(
                        CompositionTypeSyntax(
                            elements: CompositionTypeElementListSyntax(
                                inherited.enumerated().map { offset, type in
                                    CompositionTypeElementSyntax(
                                        type: type,
                                        ampersand: offset == inherited.indices.last
                                            ? nil : .binaryOperator("&", leadingTrivia: .space, trailingTrivia: .space)
                                    )
                                }
                            )
                        )
                    )
                    : inherited.first
            )
        }

        private static func suppressesCopyable(_ declaration: AssociatedTypeDeclSyntax) -> Bool {
            declaration.inheritanceClause?.inheritedTypes.contains { inherited in
                contains(inherited.type) { $0.as(SuppressedTypeSyntax.self)?.type.trimmedDescription.hasSuffix("Copyable") == true }
            } ?? false
        }

        private static func namesAssociatedType(_ token: TokenSyntax, _ associated: Set<String>) -> Bool {
            guard let base = token.parent?.as(IdentifierTypeSyntax.self), let member = base.parent?.as(MemberTypeSyntax.self)
            else { return false }
            return member.baseType.id == base.id && associated.contains(member.name.text)
        }

        private static func contains(_ node: some SyntaxProtocol, where matches: (Syntax) -> Bool) -> Bool {
            matches(Syntax(node)) || node.children(viewMode: .sourceAccurate).contains { contains($0, where: matches) }
        }

        private static func stores(_ type: TypeSyntax, any names: Set<String>, directly: Bool) -> Bool {
            func holds(_ inner: TypeSyntax) -> Bool { stores(inner, any: names, directly: directly) }
            if let identifier = type.as(IdentifierTypeSyntax.self) {
                if names.contains(identifier.name.text) { return true }
                if directly && identifier.name.text != "Optional" { return false }
                return identifier.genericArgumentClause?.arguments.contains { argument in
                    guard case .type(let value) = argument.argument else { return false }
                    return holds(value)
                } ?? false
            }
            if let member = type.as(MemberTypeSyntax.self) {
                return member.baseType.trimmedDescription == "Self" && names.contains(member.name.text)
            }
            if let optional = type.as(OptionalTypeSyntax.self) { return holds(optional.wrappedType) }
            if let optional = type.as(ImplicitlyUnwrappedOptionalTypeSyntax.self) { return holds(optional.wrappedType) }
            if let tuple = type.as(TupleTypeSyntax.self) { return tuple.elements.contains { holds($0.type) } }
            guard !directly else { return false }
            if let array = type.as(ArrayTypeSyntax.self) { return holds(array.element) }
            if let dictionary = type.as(DictionaryTypeSyntax.self) { return holds(dictionary.key) || holds(dictionary.value) }
            return false
        }

        private static func isGetterOnly(_ binding: PatternBindingSyntax) -> Bool {
            guard let accessors = binding.accessorBlock?.accessors else { return false }
            switch accessors {
            case .accessors(let list):
                guard list.count == 1, let accessor = list.first else { return false }
                return accessor.accessorSpecifier.tokenKind == .keyword(.get)
                    && accessor.body == nil

            case .getter:
                return false
            }
        }
    }

    extension Algebra.Shape.Failure {
        package init(converting error: any Swift.Error) {
            self = error as? Algebra.Shape.Failure ?? Algebra.Shape.Failure(String(describing: error))
        }
    }
#endif
