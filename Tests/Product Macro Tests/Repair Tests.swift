#if Macro
    import Product_Macro
    import Testing

    @Memberwise private struct Grouped { var a, b: Int }

    private enum State: Equatable { case idle }
    @Memberwise private struct Holder {
        var n: Int
        private var state: State = .idle
        var current: State { state }
    }
    public struct Visible { var x: Hidden }
    struct Hidden {}
    @Memberwise public struct Exposed { var x: Hidden }
    @Memberwise public struct Defaulted {
        public var n: Int = Defaulted.d
        static let d = 1
    }
    @Draft public struct Guarded {
        public private(set) var a: Int
        private var secret: Int = 1
    }

    @Memberwise private struct Closures {
        var a: @Sendable () -> Void
        var b: ((Int) -> Int)
    }
    @Draft(excluding: "a") private struct KeptClosure {
        var a: ((Int) -> Int)
        var n: Int
    }
    private enum Readers {
        @Product protocol Ports {
            var v: () -> Void { get }
            var w: @Sendable () -> Void { get }
        }
    }

    @Memberwise private struct Optionals {
        var a: Int?
        var b: Int!
        var n: Int
    }

    @Draft private struct SelfRelative {
        var n: Int = Self.d
        var k: [Self.K] = []
        static let d = 1
        struct K {}
    }

    private enum Overlapping {
        @Product protocol Ports {
            var f: Int { get }
            func f(_ x: Int) -> Int
        }
    }

    private enum Joined {
        @Product protocol Ports {
            associatedtype A: Hashable, Sendable
            var a: A { get }
        }
    }

    private enum Commented {
        @Product protocol Ports {
            func f(
                _ x: Int
            ) -> Int
        }
    }

    @propertyWrapper private struct Reader<Value> {
        let path: KeyPath<String, Value>
        init(_ path: KeyPath<String, Value>) { self.path = path }
        var wrappedValue: Value { "abc"[keyPath: path] }
    }
    @Memberwise private struct Wrapped {
        @Reader(\.count) var count: Int
        var n: Int
    }

    private struct Linear: ~Copyable { let n: Int }
    @Memberwise private struct Owned: ~Copyable {
        var value: Linear
        var n: Int
        var action: () -> Void
    }

    @Draft private struct Named { var newValue: Int }
    @Draft(excluding: "default") private struct Keyword {
        var `default`: Int
        var other: Int
    }

    @Memberwise private struct SelfField { var `self`: Int }
    private enum SelfParameter {
        @Product protocol Ports {
            var `self`: Int { get }
            func f(self: Int) -> Int
        }
    }

    private enum AssociatedSelf {
        @Product protocol Ports {
            associatedtype A
            func f(_ x: Self.A) -> Self.A
        }
    }

    private enum Unwrapped {
        @Product protocol Ports {
            func f(_ x: Int!) -> Int!
        }
    }

    @_Structural private enum Qualified<V: ~Swift.Copyable>: ~Swift.Copyable { case a(V) }
    @_Structural private enum Bare<V: ~Copyable>: ~Copyable { case a }
    @_Structural private enum Paired<V>: ~Copyable { case a((V, Int)) }
    @_Structural private enum Parenthesized<V: ~Copyable>: ~Copyable { case a((V)) }
    @_Structural private enum Constrained<V>: ~Copyable where V: ~Copyable { case a(V) }
    @_Structural private enum Scoped<V: ~Copyable & ~Escapable>: ~Copyable, ~Escapable { case a(V) }

    private func requireCopyable<Value: Copyable>(_: borrowing Value) {}

    @Suite
    private struct `Repair Tests` {
        @Test func `grouped bindings and private storage derive an initializer`() {
            #expect(Grouped(a: 1, b: 2).b == 2)
            #expect(Holder(n: 1).current == .idle)
            #expect((Exposed(x: Hidden()).x as Any) is Hidden)
            #expect(Defaulted().n == 1)
            #expect(Guarded(Guarded.Draft(a: 2, secret: 3)).a == 2)
        }

        @Test func `wrapped function types escape`() {
            var kept = KeptClosure(a: { $0 }, KeptClosure.Draft(n: 1))
            kept.draft.n = 2
            #expect(Closures(a: {}, b: { $0 + 1 }).b(1) == 2)
            #expect(kept.n == 2)
            let ports = Readers.Product(v: {}, w: {})
            ports.v()
        }

        @Test func `optional storage may be omitted`() {
            #expect(Optionals(n: 1).a == nil)
            #expect(Optionals(n: 1).b == nil)
        }

        @Test func `draft reads Self as the outer type`() {
            #expect(SelfRelative.Draft().n == 1)
        }

        @Test func `a property and an operation of one name are two fields`() {
            let ports = Overlapping.Product(f_x: { $0 + 1 }, f: 1)
            #expect(ports.f == 1)
            #expect(ports.f(2) == 3)
        }

        @Test func `several constraints compose`() {
            #expect(Joined.Product(a: 1).a == 1)
        }

        @Test func `a comment after the last parameter is not forwarded`() {
            #expect(Commented.Product(f: { $0 }).f(3) == 3)
        }

        @Test func `a wrapper built from a key path is settled by its attribute`() {
            #expect(Wrapped(n: 1).count == 3)
        }

        @Test func `noncopyable storage is consumed`() {
            let owned = Owned(value: Linear(n: 2), n: 1, action: {})
            #expect(owned.value.n == 2)
        }

        @Test func `draft accepts properties named newValue and default`() {
            var named = Named(Named.Draft(newValue: 1))
            named.draft = Named.Draft(newValue: 2)
            #expect(named.newValue == 2)
            var keyword = Keyword(default: 2, Keyword.Draft(other: 1))
            keyword.draft.other = 3
            #expect(keyword.`default` == 2 && keyword.other == 3)
        }

        @Test func `names spelled self are not shadowed`() {
            #expect(SelfField(self: 4).`self` == 4)
            let ports = SelfParameter.Product(f: { $0 + 1 }, self: 1)
            #expect(ports.f(self: 2) == 3)
        }

        @Test func `an associated type named through Self keeps its meaning`() {
            #expect(AssociatedSelf.Product<Int>(f: { $0 }).f(5) == 5)
        }

        @Test func `implicitly unwrapped parameters are stored as optionals`() {
            #expect(Unwrapped.Product(f: { $0 }).f(6) == 6)
        }

        @Test func `suppressed sums state exactly the capabilities they have`() {
            #expect(Qualified<Int>.a(1) == .a(1))
            _ = Paired<Int>.a((1, 2))
            _ = Bare<Int>.a
            #expect(Parenthesized<Int>.a((1)) == .a(1))
            #expect(Constrained<Int>.a(1) == .a(1))
            requireCopyable(Qualified<Int>.a(1))
        }
    }
#endif
