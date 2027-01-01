#if SQL
    import SwiftSyntaxMacrosGenericTestSupport
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang)
    struct `Plugin.Isolation.Main Tests` {
        @Test func `a collation on the main actor is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseCollation' must be 'nonisolated func' when default isolation is '@MainActor'", line: 1, column: 1)
                ]
            ) {
                "#FailedCheck(collation: order)"
            } expansion: {
                ""
            }
        }

        @Test func `a property on the main actor is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseFunction' must be 'nonisolated var' when default isolation is '@MainActor'", line: 1, column: 1)
                ]
            ) {
                "#FailedCheck(property: day)"
            } expansion: {
                ""
            }
        }

        @Test func `a function on the main actor is refused`() {
            expectExpansion(
                diagnostics: [
                    DiagnosticSpec(message: "'@DatabaseFunction' must be 'nonisolated func' when default isolation is '@MainActor'", line: 1, column: 1)
                ]
            ) {
                "#FailedCheck(function: half)"
            } expansion: {
                ""
            }
        }
    }
#endif
