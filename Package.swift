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
        .package(url: "https://github.com/rule-codes/diagnostic", branch: "main"),
        .package(url: "https://github.com/rule-codes/algebra", branch: "main", traits: [.defaults, "Syntax"]),
        .package(url: "https://github.com/rule-codes/operation", branch: "main", traits: [.defaults, "Syntax"]),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "604.0.0"..<"605.0.0"),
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
                .product(name: "Diagnostic Test Support", package: "diagnostic"),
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
                .product(name: "Algebra Shape Macro Support", package: "algebra"),
                .product(name: "Operation Syntax", package: "operation"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
            ]
        ),
        .macro(
            name: "Product Macro Plugin",
            dependencies: [
                .target(name: "Product Syntax"),
                .product(name: "Algebra Shape Macro Support", package: "algebra"),
                .product(name: "Operation Syntax", package: "operation"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
            ]
        ),
        .testTarget(
            name: "Product Macro Tests",
            dependencies: [
                .product(name: "Operation Syntax", package: "operation"),
                .target(name: "Product Macro"),
                .target(name: "Product Macro Plugin"),
                .target(name: "Product Syntax"),
                .product(name: "SwiftParser", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacroExpansion", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacrosGenericTestSupport", package: "swift-syntax"),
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
