#if Macro
    import Product_Macro
    import Testing

    @Memberwise
    @Draft(excluding: "id", "created")
    private struct ValueRecord: Equatable, Sendable {
        var id: Int
        var title: String = ""
        var completed: Bool = false
        var created: Int
    }

    @Memberwise
    @Draft(excluding: "id")
    private struct GenericRecord<Element>: Equatable, Sendable {
        var id: Int
        var title: String = ""
    }

    @Memberwise
    private struct ClosureRecord {
        let plain: () -> Int
        let attributed: @Sendable () -> Int
    }

    @Memberwise
    private struct DefaultedRecord {
        enum Kind: Equatable {
            case url
            case path
        }

        let name: String
        @Default(Kind.url) let kind: Kind
        @Default(nil) let note: String?
        @Default([]) let traits: [String]
        @Default([:]) let counts: [String: Int]
        @Default(10_000) let rows: UInt
    }

    @Test private func `initializer gives a constant its stated default`() {
        let stated = DefaultedRecord(name: "a", kind: .path, note: "b", traits: ["c"], counts: ["d": 2], rows: 1)
        #expect(stated.kind == .path && stated.note == "b" && stated.traits == ["c"] && stated.counts == ["d": 2] && stated.rows == 1)
        let bare = DefaultedRecord(name: "a")
        #expect(bare.kind == .url && bare.note == nil && bare.traits.isEmpty && bare.counts.isEmpty && bare.rows == 10_000)
    }

    @Test private func `initializer keeps attributed closures`() {
        let record = ClosureRecord(plain: { 1 }, attributed: { 2 })
        #expect(record.plain() == 1 && record.attributed() == 2)
    }

    @Test private func `draft is the complementary product`() {
        var record = ValueRecord(id: 1, created: 123)
        #expect(record.draft == ValueRecord.Draft())
        let original = record
        record.draft = original.draft
        #expect(record == original)
        let first = ValueRecord.Draft(title: "First", completed: true)
        record.draft = first
        #expect(record.draft == first)
        #expect(record.id == 1 && record.created == 123)
        let second = ValueRecord.Draft(title: "Second")
        record.draft = second
        #expect(record == ValueRecord(id: 1, second, created: 123))
        #expect(GenericRecord<Int>(id: 2, .init(title: "Generic")).draft.title == "Generic")
    }

    extension ValueRecord.Draft: Equatable, Sendable {}
#endif
