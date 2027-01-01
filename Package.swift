// swift-tools-version: 6.4

import CompilerPluginSupport
import PackageDescription

let package = Package(
    name: "product",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Product", targets: ["Product"]),
        .library(name: "Product Macro", targets: ["Product Macro"]),
        .library(name: "Product Syntax", targets: ["Product Syntax"]),
    ],
    traits: [
        .trait(
            name: "Macro",
            description: "Product Macro: the macros @Product, @Memberwise, @Draft and @_Structural, which take swift-syntax, algebra and operation",
            enabledTraits: ["Syntax"]
        ),
        .trait(
            name: "Syntax",
            description: "Product Syntax: Algebra.Shape.Syntax.Requirements, a protocol's requirements read as a product shape, for macros"
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/compiler", branch: "main"),
        .package(url: "https://github.com/rule-codes/algebra", branch: "main", traits: [.defaults, "Syntax"]),
        .package(url: "https://github.com/rule-codes/operation", branch: "main", traits: [.defaults, "Syntax"]),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "604.0.0"..<"605.0.0"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "Product",
            dependencies: [],
            path: "Sources/Product"
        ),
        .testTarget(
            name: "Product Tests",
            dependencies: [
                .target(name: "Product"),
                .product(name: "Compiler Test Support", package: "compiler"),
            ],
            path: "Tests/Product Tests",
            resources: [.copy("Fixtures")]
        ),
        .target(
            name: "Product Macro",
            dependencies: [
                .target(name: "Product Macro Plugin")
            ]
        ),
        .target(
            name: "Product Syntax",
            dependencies: [
                .product(name: "Algebra Shape Syntax", package: "algebra"),
                .product(name: "Operation Syntax", package: "operation"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
            ]
        ),
        .macro(
            name: "Product Macro Plugin",
            dependencies: [
                .target(name: "Product Syntax"),
                .product(name: "Algebra Shape Syntax", package: "algebra", condition: .when(traits: ["Macro"])),
                .product(name: "Operation Syntax", package: "operation", condition: .when(traits: ["Macro"])),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax", condition: .when(traits: ["Macro"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Macro"])),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax", condition: .when(traits: ["Macro"])),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax", condition: .when(traits: ["Macro"])),
            ]
        ),
        .testTarget(
            name: "Product Macro Tests",
            dependencies: [
                .product(name: "Algebra Shape Syntax", package: "algebra", condition: .when(traits: ["Macro"])),
                .product(name: "Operation Syntax", package: "operation", condition: .when(traits: ["Macro"])),
                .target(name: "Product Macro"),
                .target(name: "Product Macro Plugin"),
                .target(name: "Product Syntax"),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Macro"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Macro"])),
                .product(name: "SwiftSyntaxMacroExpansion", package: "swift-syntax", condition: .when(traits: ["Macro"])),
                .product(name: "SwiftSyntaxMacrosGenericTestSupport", package: "swift-syntax", condition: .when(traits: ["Macro"])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions", condition: .when(traits: ["Macro"])),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
