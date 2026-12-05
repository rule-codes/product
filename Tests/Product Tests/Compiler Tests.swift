#if os(macOS)
    import Diagnostic_Test_Support
    import Foundation
    import Testing

    enum `Compiler Tests` {}

    extension `Compiler Tests` {
        @Suite
        private struct `Variadic parameter capabilities remain constrained by the compiler` {
            @Test
            func `variadic parameters cannot suppress element capabilities`() throws {
                let fixture = try #require(Bundle.module.resourceURL)
                    .appendingPathComponent("Fixtures")
                    .appendingPathComponent("Suppressed Variadic Elements.swift")
                let run = try Compiler.run([
                    "-enable-upcoming-feature", "MemberImportVisibility",
                    "-warnings-as-errors",
                    "-typecheck",
                    "-swift-version", "6",
                    "-enable-experimental-feature", "Lifetimes",
                    "-enable-experimental-feature", "MoveOnlyTuples",
                    "-module-name", "Proof",
                    fixture.path,
                ])

                #expect(run.rejected, "Fixture unexpectedly typechecked")
                #expect(run.output.contains("cannot suppress '~Copyable'"))
                #expect(run.output.contains("cannot suppress '~Escapable'"))
                #expect(run.output.contains("each Element"))
            }
        }
    }
#endif
