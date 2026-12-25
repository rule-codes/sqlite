#if SQL && CloudKit
    import IETF_RFC_9562
    import SQLite_CloudKit
    import SQLite_SQL
    import Testing

    #if Tagged
        import Tagged
    #endif

    private struct Number: SQLite.Sync.Identifier, CustomStringConvertible {
        let description: String
    }

    @Suite struct `SQLite.Sync.Identifier Tests` {
        @Test func `an identifier with a description is spelled by it`() {
            #expect(Number(description: "7").text == "7")
        }

        @Test func `a UUID is spelled in lower case`() throws {
            let id = try IETF.RFC.`9562`.UUID("DEADBEEF-0000-4000-8000-000000000001")
            #expect(id.text == "deadbeef-0000-4000-8000-000000000001")
        }

        #if Tagged
            @Test func `a tagged identifier is spelled as its underlying one`() {
                #expect(Tagged<Self, Number>(Number(description: "7")).text == "7")
            }
        #endif
    }
#endif
