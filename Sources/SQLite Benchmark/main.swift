#if SQL
    import Byte
    import ISO_9075_3
    import Path
    import SQL
    import SQLite
    import SQLite_SQL
    import Synchronization
    import struct File_System.File

    let clock = ContinuousClock()

    func report(_ name: String, _ variant: String, operations: Int, _ elapsed: Duration) {
        report(name, variant, operations: operations, elapsed.nanoseconds)
    }

    func report(_ name: String, _ variant: String, operations: Int, _ nanoseconds: Double) {
        let each = nanoseconds / Double(operations)
        let unit =
            each >= 1_000_000
            ? "\(hundredths(each / 1_000_000)) ms"
            : each >= 1_000
                ? "\(hundredths(each / 1_000)) µs"
                : "\(whole(each)) ns"
        print("\(name) | \(variant) | \(operations) operations | \(unit) each")
    }

    func whole(_ value: Double) -> String {
        guard let count = Int64(exactly: value.rounded()) else { return "\(value)" }
        return "\(count)"
    }

    func hundredths(_ value: Double) -> String {
        guard let count = Int64(exactly: (value * 100).rounded()) else { return "\(value)" }
        let fraction = count % 100
        return "\(count / 100).\(fraction < 10 ? "0" : "")\(fraction)"
    }

    enum Batch {
    }

    func fastest<Failure: Swift.Error>(_ body: () throws(Failure) -> Void) throws(Failure) -> Duration {
        var best = Duration.seconds(1_000_000)
        for _ in stride(from: 0, to: Batch.count, by: 1) {
            let start = clock.now
            try body()
            best = min(best, clock.now - start)
        }
        return best
    }

    func fastest<Failure: Swift.Error>(_ body: () async throws(Failure) -> Void) async throws(Failure) -> Duration {
        var best = Duration.seconds(1_000_000)
        for _ in stride(from: 0, to: Batch.count, by: 1) {
            let start = clock.now
            try await body()
            best = min(best, clock.now - start)
        }
        return best
    }

    func scratch() throws(ISO.`9075`.`3`.Error) -> Path::Path {
        do throws(File.Path.Temporary.Error) {
            return try File.Path.Temporary.unique(prefix: "sqlite-benchmark-", suffix: ".sqlite")
        } catch {
            throw .connection("no scratch file: \(error)")
        }
    }

    func opened(_ configuration: SQLite.Configuration = SQLite.Configuration()) throws(ISO.`9075`.`3`.Error) -> SQLite.Database {
        let path = try scratch()
        do throws(SQLite.Error) {
            return try SQLite.Database(path: path, configuration: configuration)
        } catch {
            throw ISO.`9075`.`3`.Error(error)
        }
    }

    func memory() throws(ISO.`9075`.`3`.Error) -> SQLite.Database {
        do throws(SQLite.Error) {
            return try SQLite.Database()
        } catch {
            throw ISO.`9075`.`3`.Error(error)
        }
    }

    func followedReads(listeners count: Int, writes: Int) async throws(ISO.`9075`.`3`.Error) {
        let database = try opened()
        try await database.write { connection throws(ISO.`9075`.`3`.Error) in
            try connection.execute(
                script: "CREATE TABLE followed (id INTEGER PRIMARY KEY, n INTEGER NOT NULL); CREATE TABLE other (id INTEGER PRIMARY KEY, n INTEGER NOT NULL)"
            )
        }
        let listeners = (0..<count).map { _ in Listener() }
        let runs = Runs()
        let (started, signal) = AsyncStream<Void>.makeStream()
        let tasks = listeners.map { listener in Task { try await listener.listen(to: database, counting: runs, started: signal) } }
        var ready = 0
        if count > 0 {
            for await _ in started {
                ready += 1
                if ready == count { break }
            }
        }
        for table in ["other", "followed"] {
            let insert: ISO.`9075`.`2`.Fragment = "INSERT INTO \(raw: table) (n) VALUES (\(7))"
            let before = runs.value
            let elapsed = try await fastest { () async throws(ISO.`9075`.`3`.Error) in
                for _ in 0..<writes {
                    try await database.write { connection throws(ISO.`9075`.`3`.Error) in _ = try connection.execute(insert) }
                }
            }
            report(
                "write with \(count) followed reads",
                "to a table they \(table == "other" ? "do not read" : "read") (\(whole(Double(runs.value &- before) / Double(Batch.count) / Double(writes))) rereads a write)",
                operations: writes,
                elapsed
            )
        }
        for task in tasks { task.cancel() }
        database.close()
    }

    func smallReads(_ count: Int) async throws(ISO.`9075`.`3`.Error) {
        let database = try opened()
        try await database.write { connection throws(ISO.`9075`.`3`.Error) in
            try connection.execute(script: "CREATE TABLE item (id INTEGER PRIMARY KEY, n INTEGER NOT NULL); INSERT INTO item VALUES (1, 7)")
        }
        var elapsed = try await fastest { () async throws(ISO.`9075`.`3`.Error) in
            for _ in 0..<count {
                _ = try await database.read { connection throws(ISO.`9075`.`3`.Error) in try one(connection) }
            }
        }
        report("one-row read", "await read (a hop to the reader's thread)", operations: count, elapsed)

        try synchronousReads(count, in: database)

        elapsed = try await fastest { () async throws(ISO.`9075`.`3`.Error) in
            for _ in 0..<count {
                try await database.write { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in }
            }
        }
        report("one-row read", "await write, empty body", operations: count, elapsed)
        database.close()
    }

    let selectOne: ISO.`9075`.`2`.Fragment = "SELECT n FROM item WHERE id = 1"

    func one(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Int {
        var total = 0
        _ = try connection.fetchAll(selectOne) { row throws(ISO.`9075`.`3`.Error) in
            if case .int(let n) = try row.value(at: 0) { total &+= Int(n) }
        }
        return total
    }

    func synchronousReads(_ count: Int, in database: SQLite.Database) throws(ISO.`9075`.`3`.Error) {
        var elapsed = try fastest { () throws(ISO.`9075`.`3`.Error) in
            for _ in 0..<count {
                _ = try database.read { connection throws(ISO.`9075`.`3`.Error) in try one(connection) }
            }
        }
        report("one-row read", "synchronous read (the caller's thread)", operations: count, elapsed)

        elapsed = try fastest { () throws(ISO.`9075`.`3`.Error) in
            for _ in 0..<count {
                try database.read { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in }
            }
        }
        report("one-row read", "synchronous read, empty body (begin and commit only)", operations: count, elapsed)
    }

    func rows(_ count: Int) async throws(ISO.`9075`.`3`.Error) {
        let database = try opened()
        try await database.write { connection throws(ISO.`9075`.`3`.Error) in
            try connection.execute(
                script: "CREATE TABLE wide (id INTEGER PRIMARY KEY, a TEXT, b TEXT, c TEXT, d INTEGER, e REAL, f TEXT, g TEXT)"
            )
            for number in 0..<count {
                let values: [ISO.`9075`.`2`.Value] = [
                    .text("name \(number)"), .text("a longer piece of text for row \(number), as a title would be"),
                    .text("c\(number)"), .int(Int64(number)), .double(Double(number) / 3), .text("f\(number)"),
                    .text("g\(number)"),
                ]
                let insert: ISO.`9075`.`2`.Fragment = """
                    INSERT INTO wide (a, b, c, d, e, f, g) \
                    VALUES (\(values[0]), \(values[1]), \(values[2]), \(values[3]), \(values[4]), \(values[5]), \(values[6]))
                    """
                try SQL.Expression<()>(insert).execute(connection)
            }
        }
        try readRows(count, in: database)
        database.close()
    }

    func readRows(_ count: Int, in database: SQLite.Database) throws(ISO.`9075`.`3`.Error) {
        let select: ISO.`9075`.`2`.Fragment = "SELECT id, a, b, c, d, e, f, g FROM wide"
        for columns: [Ordinal] in [[0, 1, 2, 3, 4, 5, 6, 7], [0]] {
            let start = clock.now
            let total = try database.read { connection throws(ISO.`9075`.`3`.Error) -> Int in
                var total = 0
                _ = try connection.fetchAll(select) { row throws(ISO.`9075`.`3`.Error) in
                    for index in columns {
                        if case .text(let text) = try row.value(at: index) { total &+= text.utf8.count }
                    }
                }
                return total
            }
            report("\(count) rows of 8 columns", "\(columns.count) column\(columns.count == 1 ? "" : "s") read (\(total))", operations: count, clock.now - start)
        }
        let start = clock.now
        let kept = try database.read { connection throws(ISO.`9075`.`3`.Error) -> Int in
            try connection.fetchAll(select) { row throws(ISO.`9075`.`3`.Error) in try SQL.Row(row) }.count
        }
        report("\(count) rows of 8 columns", "every row kept (\(kept))", operations: count, clock.now - start)
        let spans = clock.now
        let viewed = try database.read { connection throws(ISO.`9075`.`3`.Error) -> Int in
            var total = 0
            _ = try connection.fetchAll(select) { row throws(ISO.`9075`.`3`.Error) in
                for index: Ordinal in [1, 2, 3, 6, 7] {
                    total &+= try row.text(at: index)?.count ?? 0
                }
            }
            return total
        }
        report("\(count) rows of 8 columns", "the text columns as spans (\(viewed))", operations: count, clock.now - spans)
    }

    func binds() async throws(ISO.`9075`.`3`.Error) {
        let database = try opened()
        try await database.write { connection throws(ISO.`9075`.`3`.Error) in
            try connection.execute(script: "CREATE TABLE text (id INTEGER PRIMARY KEY, body TEXT); CREATE TABLE blob (id INTEGER PRIMARY KEY, body BLOB)")
        }
        let text = String(repeating: "x", count: 1_024)
        var start = clock.now
        try await database.write { connection throws(ISO.`9075`.`3`.Error) in
            for _ in 0..<20_000 { try SQL.Expression<()>("INSERT INTO text (body) VALUES (\(ISO.`9075`.`2`.Value.text(text)))" as ISO.`9075`.`2`.Fragment).execute(connection) }
        }
        report("insert in one transaction", "1 KB of text", operations: 20_000, clock.now - start)

        let blob = [Byte](repeating: Byte(bitPattern: 7), count: 1_048_576)
        start = clock.now
        try await database.write { connection throws(ISO.`9075`.`3`.Error) in
            for _ in 0..<200 { try SQL.Expression<()>("INSERT INTO blob (body) VALUES (\(ISO.`9075`.`2`.Value.blob(blob)))" as ISO.`9075`.`2`.Fragment).execute(connection) }
        }
        report("insert in one transaction", "1 MB blob", operations: 200, clock.now - start)
        database.close()
    }

    func writeTail(
        _ count: Int,
        _ variant: String,
        pragmas: String? = nil,
        checkpoint: SQLite.Configuration.Checkpoint? = nil,
        bursts: Bool = false
    ) async throws(ISO.`9075`.`3`.Error) {
        var configuration = SQLite.Configuration()
        configuration.checkpoint = checkpoint
        if let pragmas {
            configuration.prepare { connection throws(ISO.`9075`.`3`.Error) in try connection.execute(script: pragmas) }
        }
        let database = try opened(configuration)
        try await database.write { connection throws(ISO.`9075`.`3`.Error) in
            try connection.execute(script: "CREATE TABLE entry (id INTEGER PRIMARY KEY, body TEXT)")
        }
        let body = String(repeating: "y", count: 2_048)
        var each: [Duration] = []
        each.reserveCapacity(count)
        for index in 0..<count {
            if bursts, index % 50 == 49 { try await pause() }
            let start = clock.now
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try SQL.Expression<()>("INSERT INTO entry (body) VALUES (\(ISO.`9075`.`2`.Value.text(body)))" as ISO.`9075`.`2`.Fragment).execute(connection)
            }
            each.append(clock.now - start)
        }
        each.sort()
        let name = "\(count) writes of 2 KB\(bursts ? " in bursts of 50" : ""), \(variant)"
        let ranks = [("median", count / 2), ("99th percentile", count * 99 / 100), ("5th slowest", count - 5), ("slowest", count - 1)]
        for (rank, index) in ranks where index >= 0 && index < each.count {
            report(name, rank, operations: 1, each[index])
        }
        let slow = each.count(where: { $0 > .milliseconds(1) })
        print("\(name) | writes over 1 ms | \(slow)")
        let start = clock.now
        try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.`3`.Error) in
            try connection.execute(script: "PRAGMA wal_checkpoint(PASSIVE)")
        }
        report(name, "one checkpoint afterwards", operations: 1, clock.now - start)
        database.close()
    }

    func pause() async throws(ISO.`9075`.`3`.Error) {
        do {
            try await clock.sleep(for: .milliseconds(2))
        } catch {
            throw .execution("cancelled: \(error)")
        }
    }

    func fetches(_ count: Int, in database: SQLite.Database, _ kind: String) throws(ISO.`9075`.`3`.Error) {
        for each in [0, 1, 2, 10, 100] {
            let elapsed = try fastest { () throws(ISO.`9075`.`3`.Error) in
                for _ in 0..<count {
                    _ = try database.read { connection throws(ISO.`9075`.`3`.Error) -> Int in
                        var total = 0
                        for _ in stride(from: 0, to: each, by: 1) { total &+= try one(connection) }
                        return total
                    }
                }
            }
            report("synchronous read, \(kind)", "\(each) fetches in the scope", operations: count, elapsed)
        }
        let typed = try fastest { () throws(ISO.`9075`.`3`.Error) in
            for _ in 0..<count {
                _ = try database.read { connection throws(ISO.`9075`.`3`.Error) -> Int in
                    var total = 0
                    for _ in 0..<100 { total &+= try SQL.Expression<Int>(selectOne).fetch.one(connection) ?? 0 }
                    return total
                }
            }
        }
        report("synchronous read, \(kind)", "100 fetches decoded as Int", operations: count, typed)
        let text = try fastest { () throws(ISO.`9075`.`3`.Error) in
            for _ in 0..<count {
                _ = try database.read { connection throws(ISO.`9075`.`3`.Error) -> Int in
                    var total = 0
                    for _ in 0..<100 { total &+= try SQL.Expression("SELECT n FROM item WHERE id = 1" as ISO.`9075`.`2`.Fragment, as: Int.self).fetch.one(connection) ?? 0 }
                    return total
                }
            }
        }
        report("synchronous read, \(kind)", "100 fetches from text, decoded as Int", operations: count, text)
    }

    func fetchCosts(_ count: Int) async throws(ISO.`9075`.`3`.Error) {
        for (kind, database) in [("file", try opened()), ("memory", try memory())] {
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(script: "CREATE TABLE item (id INTEGER PRIMARY KEY, n INTEGER NOT NULL); INSERT INTO item VALUES (1, 7)")
            }
            try fetches(count, in: database, kind)
            database.close()
        }
    }

    func hops(_ count: Int, in database: SQLite.Database, write: Bool, fetching: Bool = false) async throws(ISO.`9075`.`3`.Error) -> Stamps {
        var best: Stamps?
        for _ in stride(from: 0, to: Batch.count, by: 1) {
            var stamps = Stamps()
            for _ in stride(from: 0, to: count, by: 1) {
                let before = clock.now
                let inside: (ContinuousClock.Instant, ContinuousClock.Instant) =
                    if write {
                        try await database.write { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in
                            let start = clock.now
                            return (start, clock.now)
                        }
                    } else {
                        try await database.read { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in
                            let start = clock.now
                            if fetching { _ = try one(connection) }
                            return (start, clock.now)
                        }
                    }
                stamps.add(before, inside)
            }
            if best.map({ stamps.whole < $0.whole }) ?? true { best = stamps }
        }
        return best ?? Stamps()
    }

    @MainActor func hopsOnMain(_ count: Int, in database: SQLite.Database, write: Bool) async throws(ISO.`9075`.`3`.Error) -> Stamps {
        try await hops(count, in: database, write: write)
    }

    @concurrent func hopsOnPool(_ count: Int, in database: SQLite.Database, write: Bool, fetching: Bool = false) async throws(ISO.`9075`.`3`.Error) -> Stamps {
        try await hops(count, in: database, write: write, fetching: fetching)
    }

    func roundsOfThreeMicroseconds() -> Int {
        var count = 0
        let start = clock.now
        count = stride(from: 0, to: 10_000_000, by: 1).reduce(count) { ($0 &* 31) &+ $1 }
        let each = (clock.now - start) / 10_000_000
        Kept.last.store(count, ordering: .relaxed)
        return max(1, Int(exactly: (Duration.microseconds(3) / each).rounded(.towardZero)) ?? 1)
    }

    @concurrent func bareHops(_ count: Int) async {
        let rounds = roundsOfThreeMicroseconds()
        let idle = Idle()
        let pooled = Pooled()
        for (work, name) in [(0, "that does nothing"), (rounds, "that works for 3 µs")] {
            var total = 0
            var elapsed = await fastest { for _ in 0..<count { total &+= await idle.work(work) } }
            report("a call \(name)", "to an actor on a thread of its own, from the pool", operations: count, elapsed)
            elapsed = await fastest { for _ in 0..<count { total &+= await pooled.work(work) } }
            report("a call \(name)", "to an actor on the pool, from the pool", operations: count, elapsed)
            Kept.last.store(total, ordering: .relaxed)
        }
    }

    func hopCosts(_ count: Int) async throws(ISO.`9075`.`3`.Error) {
        await bareHops(count)
        let database = try opened()
        try await database.write { connection throws(ISO.`9075`.`3`.Error) in
            try connection.execute(script: "CREATE TABLE item (id INTEGER PRIMARY KEY, n INTEGER NOT NULL); INSERT INTO item VALUES (1, 7)")
        }
        let fetching = try await hopsOnPool(count, in: database, write: false, fetching: true)
        report("await read of one row", "from the pool, whole call", operations: count, fetching.whole)
        report("await read of one row", "from the pool, the way out", operations: count, fetching.out)
        report("await read of one row", "from the pool, the fetch", operations: count, fetching.body)
        report("await read of one row", "from the pool, commit and the way back", operations: count, fetching.back)
        for write in [false, true] {
            let name = "empty await \(write ? "write" : "read")"
            for caller in ["the main actor", "the pool"] {
                let stamps =
                    caller == "the pool"
                    ? try await hopsOnPool(count, in: database, write: write)
                    : try await hopsOnMain(count, in: database, write: write)
                report(name, "from \(caller), whole call", operations: count, stamps.whole)
                report(name, "from \(caller), the way out\(write ? " and the begin" : "")", operations: count, stamps.out)
                report(name, "from \(caller), commit and the way back", operations: count, stamps.back)
            }
            let elapsed = try await fastest { () async throws(ISO.`9075`.`3`.Error) in
                let failures = await withTaskGroup(of: ISO.`9075`.`3`.Error?.self) { group in
                    for _ in 0..<8 {
                        group.addTask { () async -> ISO.`9075`.`3`.Error? in
                            do throws(ISO.`9075`.`3`.Error) {
                                for _ in 0..<(count / 8) {
                                    if write {
                                        try await database.write { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in }
                                    } else {
                                        try await database.read { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in }
                                    }
                                }
                                return nil
                            } catch {
                                return error
                            }
                        }
                    }
                    return await group.reduce(into: [ISO.`9075`.`3`.Error]()) { failures, failure in
                        if let failure { failures.append(failure) }
                    }
                }
                if let failure = failures.first { throw failure }
            }
            report(name, "from 8 tasks on the pool at once, whole call", operations: count, elapsed)
        }
        database.close()
    }

    let chosen = Set(CommandLine.arguments.dropFirst())
    func runs(_ name: String) -> Bool { chosen.isEmpty || chosen.contains(name) }

    if runs("followed") {
        try await followedReads(listeners: 0, writes: 2_000)
        try await followedReads(listeners: 20, writes: 2_000)
    }
    if runs("reads") { try await smallReads(20_000) }
    if runs("fetches") { try await fetchCosts(20_000) }
    if runs("hops") { try await hopCosts(20_000) }
    if runs("rows") { try await rows(100_000) }
    if runs("binds") { try await binds() }
    if runs("tail") {
        let beside = SQLite.Configuration.Checkpoint.concurrent(pages: 1_000, limit: 10_000)
        for bursts in [false, true] {
            try await writeTail(5_000, "as the system has it", bursts: bursts)
            try await writeTail(5_000, "no checkpoint full sync", pragmas: "PRAGMA checkpoint_fullfsync = 0", bursts: bursts)
            try await writeTail(5_000, "no automatic checkpoint", checkpoint: .automatic(pages: 0), bursts: bursts)
            try await writeTail(5_000, "checkpoint beside the writer, from 1,000 pages", checkpoint: beside, bursts: bursts)
        }
    }

    extension Batch {
        static let count = 5
    }
#endif
