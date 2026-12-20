#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Foundation
    import Product
    import Testing

    extension Allocations {
        // WHY: set once and never mutated; the optimizer cannot fold the counted call.
        nonisolated(unsafe) static let one: Swift.Int = 1
        // WHY: set once and never mutated; the optimizer cannot fold the counted call.
        nonisolated(unsafe) static let pair = Product<Swift.Int, Swift.Int>(1, 2)
        // WHY: set once and never mutated; the optimizer cannot fold the counted call.
        nonisolated(unsafe) static let single = Product<Swift.Int>(1)
        // WHY: set once and never mutated; the optimizer cannot fold the counted call.
        nonisolated(unsafe) static let encoded = Swift.Array("[1,2]".utf8)

        @Test
        func `Product.init(_:) by hand`() {
            Self.record("Product.init(_:)", expected: 0) {
                Benchmark.consume(Product<Swift.Int, Swift.Int>(Self.one, Self.one))
            }
        }

        @Test
        func `Product.subscript(dynamicMember:) by hand`() {
            Self.record(
                "Product.subscript(dynamicMember: KeyPath<(repeat each Element), T>)",
                expected: 0
            ) { Benchmark.consume(Self.pair.1) }
        }

        @Test
        func `Product.subscript(dynamicMember:) writable by hand`() {
            var product = Self.pair
            Self.record(
                "Product.subscript(dynamicMember: WritableKeyPath<(repeat each Element), T>)",
                expected: 0
            ) { product.1 = Self.one }
            Benchmark.consume(product)
        }

        @Test
        func `Product.append(_:) by hand`() {
            Self.record("Product.append(_:)", expected: 0) { Benchmark.consume(Self.pair.append(Self.one)) }
        }

        @Test
        func `Product.append(_:_:) by hand`() {
            Self.record("Product.append(_:_:)", expected: 0) {
                Benchmark.consume(Product<Swift.Int, Swift.Int>.append(Self.pair, Self.one))
            }
        }

        @Test
        func `Product.prepend(_:) by hand`() {
            Self.record("Product.prepend(_:)", expected: 0) { Benchmark.consume(Self.pair.prepend(Self.one)) }
        }

        @Test
        func `Product.prepend(_:_:) by hand`() {
            Self.record("Product.prepend(_:_:)", expected: 0) {
                Benchmark.consume(Product<Swift.Int, Swift.Int>.prepend(Self.pair, Self.one))
            }
        }

        @Test
        func `Product.fold(_:) by hand`() {
            Self.record("Product.fold(_:)", expected: 0) { Benchmark.consume(Self.pair.fold { $0 + $1 }) }
        }

        @Test
        func `Product.fold(_:_:) by hand`() {
            Self.record("Product.fold(_:_:)", expected: 0) {
                Benchmark.consume(Product<Swift.Int, Swift.Int>.fold(Self.pair) { $0 + $1 })
            }
        }

        @Test
        func `Product.map(_:) by hand`() {
            Self.record("Product.map(_:)", expected: 0) {
                Benchmark.consume(Self.pair.map({ $0 + 1 }, { $0 &* 2 }))
            }
        }

        @Test
        func `Product.map(_:_:) by hand`() {
            Self.record("Product.map(_:_:)", expected: 0) {
                Benchmark.consume(Product<Swift.Int, Swift.Int>.map(Self.pair, { $0 + 1 }, { $0 &* 2 }))
            }
        }

        @Test
        func `Product.zip(_:) by hand`() {
            Self.record("Product.zip(_:)", expected: 0) { Benchmark.consume(Self.pair.zip(Self.pair)) }
        }

        @Test
        func `Product.zip(_:_:) by hand`() {
            Self.record("Product.zip(_:_:)", expected: 0) {
                Benchmark.consume(Product<Swift.Int, Swift.Int>.zip(Self.pair, Self.pair))
            }
        }

        @Test
        func `swapped(_:) by hand`() {
            Self.record("swapped(_:)", expected: 0) { Benchmark.consume(swapped(Self.pair)) }
        }

        @Test
        func `Product.< by hand`() {
            Self.record("Product.<(_:_:)", expected: 0) { Benchmark.consume(Self.single < Self.single) }
        }

        @Test
        func `Product.== by hand`() {
            Self.record("Product.==(_:_:)", expected: 0) { Benchmark.consume(Self.single == Self.single) }
        }

        @Test
        func `Product.hash(into:) by hand`() {
            Self.record("Product.hash(into:)", expected: 0) {
                var hasher = Hasher()
                Self.pair.hash(into: &hasher)
                Benchmark.consume(hasher.finalize())
            }
        }

        @Test
        func `Product.description by hand`() {
            Self.record("Product.description", expected: 2) { Benchmark.consume(Self.pair.description) }
        }

        @Test
        func `Product.encode(to:) by hand`() {
            let encoder = JSONEncoder()
            Self.record("Product.encode(to:)", expected: 10) {
                do { Benchmark.consume(try encoder.encode(Self.pair)) } catch {}
            }
        }

        @Test
        func `Product.init(from:) by hand`() {
            let decoder = JSONDecoder()
            let data = Data(Self.encoded)
            Self.record("Product.init(from:)", expected: 14) {
                do { Benchmark.consume(try decoder.decode(Product<Swift.Int, Swift.Int>.self, from: data)) } catch {}
            }
        }
    }
#endif
