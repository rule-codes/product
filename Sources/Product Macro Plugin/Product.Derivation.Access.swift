#if Macro
    import SwiftSyntax

    extension Product.Derivation {
        enum Access: Int, Comparable {
            case `fileprivate`
            case `internal`
            case package
            case `public`
        }
    }

    extension Product.Derivation.Access {
        static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }

        var keyword: String {
            switch self {
            case .fileprivate: "fileprivate "
            case .internal: ""
            case .package: "package "
            case .public: "public "
            }
        }

        init?(_ modifiers: DeclModifierListSyntax, setter: Bool = false) {
            for modifier in modifiers where (modifier.detail != nil) == setter {
                switch modifier.name.tokenKind {
                case .keyword(.private), .keyword(.fileprivate): self = .fileprivate
                case .keyword(.internal): self = .internal
                case .keyword(.package): self = .package
                case .keyword(.public), .keyword(.open): self = .public
                default: continue
                }
                return
            }
            return nil
        }

        init?(extension context: [Syntax]) {
            guard let modifiers = context.first?.as(ExtensionDeclSyntax.self)?.modifiers, let access = Self(modifiers) else { return nil }
            self = access
        }
    }
#endif
