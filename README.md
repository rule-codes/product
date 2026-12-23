# product

Use this package when you need a positional product of any number of copyable values, or when a protocol, or a struct's stored properties, should become a product type that you would otherwise write by hand.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/product", branch: "main")`
- `.product(name: "Product", package: "product")`
- `.product(name: "Product Macro", package: "product")`, which needs `traits: ["Macro"]` on the `.package` line
- `.product(name: "Product Syntax", package: "product")`, which needs `traits: ["Syntax"]` on the `.package` line

## Products

- `Product` (library)
- `Product Macro` (library)
- `Product Syntax` (library)

## Traits

- `Macro`
- `Syntax`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Product

- `Product` (struct)

### Product_Macro

- `Default(_:)` (macro)
- `Draft(excluding:)` (macro)
- `Memberwise()` (macro)
- `Product()` (macro)

### Product_Syntax

- `Algebra.Shape.Syntax.Requirements` (struct)
- `Algebra.Shape.Syntax.Requirements.Associated` (struct)
- `Algebra.Shape.Syntax.Requirements.Coordinate` (enum)
- `Algebra.Shape.Syntax.Requirements.Property` (struct)
- `Algebra.Shape.Syntax.Requirements.Visibility` (enum)
