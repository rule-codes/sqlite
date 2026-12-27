#if SQL
    import SQLite_Macros_Implementation
    import Testing

    @Suite(.timeLimit(.minutes(5)))
    struct `Plugin Tests` {
        @Test func `the plugin provides each macro of the package`() {
            #expect(
                Plugin().providingMacros.map { String(reflecting: $0) } == [
                    "SQLite_Macros_Implementation.Plugin.Collation",
                    "SQLite_Macros_Implementation.Plugin.Function",
                    "SQLite_Macros_Implementation.Plugin.Isolation",
                    "SQLite_Macros_Implementation.Plugin.Isolation.Main",
                ]
            )
        }
    }
#endif
