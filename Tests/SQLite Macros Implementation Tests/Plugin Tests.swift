#if SQL
    import SQLite_Macros_Implementation
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang)
    struct `Plugin Tests` {
        @Test func `the plugin provides each macro of the package`() {
            #expect(
                Plugin().providingMacros.map { ObjectIdentifier($0) } == [
                    ObjectIdentifier(Plugin.Collation.self),
                    ObjectIdentifier(Plugin.Function.self),
                    ObjectIdentifier(Plugin.Isolation.self),
                    ObjectIdentifier(Plugin.Isolation.Main.self),
                ]
            )
        }
    }
#endif
