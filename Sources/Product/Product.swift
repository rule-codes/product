@dynamicMemberLookup
@frozen
public struct Product<each Element> {

    public var values: (repeat each Element)

    @inlinable
    public init(_ values: repeat each Element) {
        self.values = (repeat each values)
    }
}

extension Product {

    @inlinable
    public subscript<T>(dynamicMember keyPath: KeyPath<(repeat each Element), T>) -> T {
        values[keyPath: keyPath]
    }

    @inlinable
    public subscript<T>(
        dynamicMember keyPath: WritableKeyPath<(repeat each Element), T>
    ) -> T {
        get { values[keyPath: keyPath] }
        set { values[keyPath: keyPath] = newValue }
    }
}

extension Product: Swift::Sendable where repeat each Element: Swift::Sendable {}

extension Product {

    @inlinable
    public consuming func append<T>(
        _ value: consuming T
    ) -> Product<repeat each Element, T> {
        Product<repeat each Element, T>(repeat each values, value)
    }

    @inlinable
    public consuming func prepend<T>(
        _ value: consuming T
    ) -> Product<T, repeat each Element> {
        Product<T, repeat each Element>(value, repeat each values)
    }
}

extension Product {

    @inlinable
    public static func append<T>(
        _ product: consuming Product,
        _ value: consuming T
    ) -> Product<repeat each Element, T> {
        product.append(value)
    }

    @inlinable
    public static func prepend<T>(
        _ product: consuming Product,
        _ value: consuming T
    ) -> Product<T, repeat each Element> {
        product.prepend(value)
    }
}

extension Product {

    @inlinable
    public consuming func fold<R, E: Swift::Error>(
        _ body: (repeat each Element) throws(E) -> R
    ) throws(E) -> R {
        try body(repeat each values)
    }
}

extension Product {

    @inlinable
    public static func fold<R, E: Swift::Error>(
        _ product: consuming Product,
        _ body: (repeat each Element) throws(E) -> R
    ) throws(E) -> R {
        try product.fold(body)
    }
}

extension Product {

    @inlinable
    public consuming func map<each NewElement, E: Swift::Error>(
        _ transforms: repeat (each Element) throws(E) -> each NewElement
    ) throws(E) -> Product<repeat each NewElement> {
        Product<repeat each NewElement>(
            repeat try (each transforms)(each values)
        )
    }
}

extension Product {

    @inlinable
    public static func map<each NewElement, E: Swift::Error>(
        _ product: consuming Product,
        _ transforms: repeat (each Element) throws(E) -> each NewElement
    ) throws(E) -> Product<repeat each NewElement> {
        try product.map(repeat each transforms)
    }
}

extension Product: Swift::BitwiseCopyable where repeat each Element: Swift::BitwiseCopyable {}

extension Product: Swift::Comparable where repeat each Element: Swift::Comparable {

    @inlinable
    public static func < (lhs: borrowing Self, rhs: borrowing Self) -> Bool {
        func order<T: Swift::Comparable>(_ a: borrowing T, _ b: borrowing T) -> Int {
            if a < b { return -1 }
            if b < a { return 1 }
            return 0
        }
        for o in repeat order(each lhs.values, each rhs.values) {
            if o < 0 { return true }
            if o > 0 { return false }
        }
        return false
    }
}

extension Product: Swift::CustomStringConvertible
where repeat each Element: Swift::CustomStringConvertible {

    @inlinable
    public var description: String {
        var parts: [String] = []
        for desc in repeat (each values).description {
            parts.append(desc)
        }
        return "(\(parts.joined(separator: ", ")))"
    }
}

#if !hasFeature(Embedded)
    extension Product: Swift::Decodable where repeat each Element: Swift::Decodable {

        @inlinable
        public init(from decoder: any Decoder) throws(any Swift::Error) {
            var container = try decoder.unkeyedContainer()
            self.init(repeat try container.decode((each Element).self))
        }
    }
#endif

#if !hasFeature(Embedded)
    extension Product: Swift::Encodable where repeat each Element: Swift::Encodable {

        @inlinable
        public func encode(to encoder: any Encoder) throws(any Swift::Error) {
            var container = encoder.unkeyedContainer()
            for value in repeat each values {
                try container.encode(value)
            }
        }
    }
#endif

extension Product: Swift::Equatable where repeat each Element: Swift::Equatable {

    @inlinable
    public static func == (lhs: borrowing Self, rhs: borrowing Self) -> Bool {
        func eq<T: Swift::Equatable>(_ a: borrowing T, _ b: borrowing T) -> Bool {
            a == b
        }
        for r in repeat eq(each lhs.values, each rhs.values) {
            if !r { return false }
        }
        return true
    }
}

extension Product: Swift::Error where repeat each Element: Swift::Error {}

extension Product: Swift::Hashable where repeat each Element: Swift::Hashable {

    @inlinable
    public func hash(into hasher: inout Hasher) {
        func combine<T: Swift::Hashable>(_ x: T, into hasher: inout Hasher) {
            hasher.combine(x)
        }
        repeat combine(each values, into: &hasher)
    }
}

extension Product {

    @inlinable
    public consuming func zip<each Other>(
        _ other: consuming Product<repeat each Other>
    ) -> Product<repeat (each Element, each Other)> {
        Product<repeat (each Element, each Other)>(
            repeat (each values, each other.values)
        )
    }
}

extension Product {

    @inlinable
    public static func zip<each Other>(
        _ product: consuming Product,
        _ other: consuming Product<repeat each Other>
    ) -> Product<repeat (each Element, each Other)> {
        product.zip(other)
    }
}
