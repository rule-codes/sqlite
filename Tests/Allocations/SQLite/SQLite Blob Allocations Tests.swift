#if SQL && ((os(macOS) || os(Linux)) && !DEBUG)
    import Benchmark
    import Byte
    import ISO_9075_2
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Testing

    private let blob = [Byte](repeating: Byte(bitPattern: 7), count: 16 << 20)

    extension Allocations {
        @Test(.timeLimit(.minutes(1)))
        func `a blob of 16 MiB is bound in bulk`() async throws {
            let database = try SQLite.Database()
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                Self.record("SQLite binds a blob of 16 MiB", expected: 7) {
                    do throws(ISO.`9075`.`3`.Error) {
                        Benchmark.consume(try #sql("SELECT length(\(blob))", as: Int.self).fetch.one(connection))
                    } catch {}
                }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `a blob of 16 MiB is decoded in bulk`() async throws {
            let database = try SQLite.Database()
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                Self.record("SQLite decodes a blob of 16 MiB", expected: 5) {
                    do throws(ISO.`9075`.`3`.Error) {
                        Benchmark.consume(try #sql("SELECT zeroblob(16777216)", as: [Byte].self).fetch.one(connection))
                    } catch {}
                }
            }
        }
    }
#endif
