#if SQL
    #if Observation
        import Dispatch
        import ISO_9075_3
        import Observation
        import SQL
        import SQL_Macros
        import SQLite
        import SQLite_SQL
        import Synchronization
        import Standard_Library_Extensions_Test_Support
        import Testing

        #if canImport(SwiftUI)
            import SQLite_SwiftUI
            import SwiftUI
        #endif

        @MainActor
        final class Deliveries {
            var count = 0
        }

        struct Titles: SQLite.Request {
            func fetch(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> [String] {
                try #sql(#"SELECT "title" FROM "reminder" ORDER BY "title""#, as: String.self).fetch.all(connection)
            }
        }

        final class Changed: Sendable {
            private let flag = Atomic<Bool>(false)

            var isTold: Bool { flag.load(ordering: .relaxed) }

            func tell() { flag.store(true, ordering: .relaxed) }
        }

        final class Freed: SQLite.Request {
            let signal: AsyncStream<Void>.Continuation

            init(_ signal: AsyncStream<Void>.Continuation) { self.signal = signal }

            deinit { signal.finish() }

            func fetch(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> [String] { try Titles().fetch(connection) }
        }

        final class Overtaken: SQLite.Request {
            let database: SQLite.Database
            let refreshed = DispatchSemaphore(value: 0)
            let fetches = Atomic<Int>(0)

            init(database: SQLite.Database) { self.database = database }

            func fetch(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> [String] {
                let titles = try Titles().fetch(connection)
                if fetches.wrappingAdd(1, ordering: .relaxed).oldValue == 0 {
                    let writing = Task.detached { [database] in try await insert("Overtaking", into: database) }
                    #expect(refreshed.wait(timeout: .now() + .seconds(10)) == .success)
                    writing.cancel()
                    do throws(ISO.`9075`.`3`.Failure<ISO.`9075`.`3`.Error>) {
                        try database.write(onCaller: { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in })
                    } catch {
                        throw error.error
                    }
                } else {
                    refreshed.signal()
                }
                return titles
            }
        }

        struct Late: SQLite.Request {
            func fetch(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> [String] {
                try #sql(#"SELECT "title" FROM "late""#, as: String.self).fetch.all(connection)
            }
        }

        struct Count: Sendable {
            var rows: Int
        }

        struct Counting: SQLite.Request {
            func fetch(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Count {
                Count(rows: try #sql(#"SELECT count(*) FROM "reminder""#, as: Int.self).fetch.one(connection) ?? 0)
            }
        }

        func reminders(file: Bool = false) async throws(ISO.`9075`.`3`.Error) -> SQLite.Database {
            let database = try Scratch.database(file: file)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "reminder" ("title" TEXT NOT NULL)"#).execute(connection)
                try #sql(#"CREATE TABLE "note" ("body" TEXT NOT NULL)"#).execute(connection)
                try #sql(#"INSERT INTO "reminder" VALUES ('Groceries')"#).execute(connection)
            }
            return database
        }

        func insert(_ title: String, into database: SQLite.Database) async throws(ISO.`9075`.`3`.Error) {
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"INSERT INTO "reminder" VALUES (\#(bind: title))"#).execute(connection)
            }
        }

        @MainActor
        @Suite(.hang) struct `SQLite.Observed.Store Tests` {
            @Test(arguments: [true, false])
            func `the store holds the fetched value at once`(file: Bool) async throws {
                let store = SQLite.Observed.Store(value: [], Titles(), database: try await reminders(file: file))
                #expect(store.value == ["Groceries"])
                #expect(!store.isLoading)
            }

            @Test func `the first fetch reads on a reader and does not wait behind an open write`() async throws {
                let database = try await reminders(file: true)
                let release = DispatchSemaphore(value: 0)
                let (entered, signal) = AsyncStream<Void>.makeStream()
                let writing = Task.detached {
                    try await database.write { connection throws(ISO.`9075`.`3`.Error) -> Bool in
                        try #sql(#"INSERT INTO "reminder" VALUES ('Held')"#).execute(connection)
                        signal.yield()
                        return release.wait(timeout: .now() + .seconds(10)) == .timedOut
                    }
                }
                for await _ in entered { break }
                let store = SQLite.Observed.Store(value: [], Titles(), database: database)
                #expect(store.value == ["Groceries"])
                release.signal()
                #expect(try await writing.value == false)
                #expect(store.value == ["Groceries", "Held"])
            }

            @Test(arguments: [true, false])
            func `when a write returns, the store holds what was written`(file: Bool) async throws {
                let database = try await reminders(file: file)
                let store = SQLite.Observed.Store(value: [], Titles(), database: database)
                var written: [String] = []
                for title in (1001...1100).map(String.init) {
                    try await insert(title, into: database)
                    written.append(title)
                    #expect(store.value == written + ["Groceries"])
                }
            }

            @Test func `when a write returns, every store holds what was written`() async throws {
                let database = try await reminders()
                let stores = (0..<4).map { _ in SQLite.Observed.Store(value: [], Titles(), database: database) }
                try await insert("Call mom", into: database)
                for store in stores { #expect(store.value == ["Call mom", "Groceries"]) }
            }

            @Test func `every later change is taken through the given scheduler, and the first is not`() async throws {
                let database = try await reminders()
                let deliveries = Deliveries()
                let scheduler = SQLite.Scheduler { change in
                    deliveries.count += 1
                    change()
                }
                let store = SQLite.Observed.Store(value: [], Titles(), database: database, scheduling: scheduler)
                #expect(deliveries.count == 0)
                try await insert("Taxes", into: database)
                #expect(store.value == ["Groceries", "Taxes"])
                #expect(deliveries.count == 1)
            }

            @Test(arguments: [true, false])
            func `a write that leaves an Equatable value equal does not change the store`(file: Bool) async throws {
                let database = try await reminders(file: file)
                let deliveries = Deliveries()
                let scheduler = SQLite.Scheduler { change in
                    deliveries.count += 1
                    change()
                }
                let store = SQLite.Observed.Store(value: [], Titles(), database: database, scheduling: scheduler)
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql(#"INSERT INTO "note" VALUES ('unrelated')"#).execute(connection)
                }
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql(#"UPDATE "reminder" SET "title" = "title""#).execute(connection)
                }
                #expect(deliveries.count == 0)
                #expect(store.value == ["Groceries"])
            }

            @Test(arguments: [true, false])
            func `a value that is not Equatable is taken again at every commit to a table it reads`(file: Bool) async throws {
                let database = try await reminders(file: file)
                let deliveries = Deliveries()
                let scheduler = SQLite.Scheduler { change in
                    deliveries.count += 1
                    change()
                }
                let store = SQLite.Observed.Store(value: Count(rows: 0), Counting(), database: database, scheduling: scheduler)
                #expect(store.value.rows == 1)
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql(#"INSERT INTO "note" VALUES ('unrelated')"#).execute(connection)
                }
                #expect(deliveries.count == 0)
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql(#"UPDATE "reminder" SET "title" = "title""#).execute(connection)
                }
                #expect(deliveries.count == 1)
                try await insert("Taxes", into: database)
                #expect(store.value.rows == 2)
                #expect(deliveries.count == 2)
            }

            @Test func `a failing fetch keeps the last value, reports the error, and is followed until it reads`() async throws {
                let database = try await reminders()
                let store = SQLite.Observed.Store(value: ["kept"], Late(), database: database)
                #expect(store.value == ["kept"])
                #expect(store.failure != nil)
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql(#"CREATE TABLE "late" ("title" TEXT NOT NULL)"#).execute(connection)
                    try #sql(#"INSERT INTO "late" VALUES ('Arrived')"#).execute(connection)
                }
                #expect(store.value == ["Arrived"])
                #expect(store.failure == nil)
            }

            @Test func `a cancelled store stops following writes, and holds no write back`() async throws {
                let database = try await reminders()
                let store = SQLite.Observed.Store(value: [], Titles(), database: database)
                store.cancel()
                try await insert("Late", into: database)
                #expect(store.value == ["Groceries"])
            }

            @Test func `a store that is gone holds no write back`() async throws {
                let database = try await reminders()
                do {
                    let store = SQLite.Observed.Store(value: [], Titles(), database: database)
                    #expect(store.value == ["Groceries"])
                }
                try await insert("Late", into: database)
            }

            @Test func `a store that starts again follows its new request only`() async throws {
                let database = try await reminders()
                let store = SQLite.Observed.Store<[String]>(value: [])
                try await store.load(Titles(), database: database)
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql(#"CREATE TABLE "late" ("title" TEXT NOT NULL)"#).execute(connection)
                }
                try await store.load(Late(), database: database)
                #expect(store.value == [])
                try await insert("Ignored", into: database)
                #expect(store.value == [])
            }

            @Test(arguments: [true, false])
            func `an awaited load returns once the first value is in and keeps following`(file: Bool) async throws {
                let database = try await reminders(file: file)
                let store = SQLite.Observed.Store<[String]>(value: [])
                try await store.load(Titles(), database: database)
                #expect(store.value == ["Groceries"])
                #expect(!store.isLoading)
                try await insert("Call mom", into: database)
                #expect(store.value == ["Call mom", "Groceries"])
            }

            @Test func `an awaited load throws the request's error and keeps the last value`() async throws {
                let database = try await reminders()
                let store = SQLite.Observed.Store(value: ["kept"])
                await #expect(throws: ISO.`9075`.`3`.Error.self) { try await store.load(Late(), database: database) }
                #expect(store.value == ["kept"])
                #expect(store.failure != nil)
            }

            @Test(arguments: [true, false])
            func `a store of a closed database fails, and keeps its value`(file: Bool) async throws {
                let database = try await reminders(file: file)
                database.close()
                let store = SQLite.Observed.Store(value: ["kept"], Titles(), database: database)
                #expect(store.failure.flatMap(SQLite.Error.Code.init) == .misuse)
                #expect(!store.isLoading)
                let loading = SQLite.Observed.Store(value: ["kept"])
                let error = await #expect(throws: ISO.`9075`.`3`.Error.self) { try await loading.load(Titles(), database: database) }
                #expect(error.flatMap(SQLite.Error.Code.init) == .misuse)
                #expect(loading.failure == error)
                #expect(!loading.isLoading)
                #expect(store.value + loading.value == ["kept", "kept"])
            }

            @Test(arguments: [true, false])
            func `a store that starts in a cancelled task fails as an interrupt`(file: Bool) async throws {
                let database = try await reminders(file: file)
                let starting = Task { @MainActor in
                    unsafe withUnsafeCurrentTask { task in unsafe task?.cancel() }
                    return SQLite.Observed.Store(value: [], Titles(), database: database)
                }
                #expect(await starting.value.failure.flatMap(SQLite.Error.Code.init) == .interrupt)
            }

            @Test func `a load that a cancel overtook throws an interrupt, and leaves the store as the cancel made it`() async throws {
                let database = try await reminders()
                for isTaskCancelled in [true, false] {
                    let store = SQLite.Observed.Store(value: ["kept"])
                    let release = DispatchSemaphore(value: 0)
                    let (entered, signal) = AsyncStream<Void>.makeStream()
                    let writing = Task.detached {
                        try await database.write { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Bool in
                            signal.yield()
                            return release.wait(timeout: .now() + .seconds(10)) == .timedOut
                        }
                    }
                    for await _ in entered { break }
                    let loading = Task.immediate { @MainActor in try await store.load(Titles(), database: database) }
                    #expect(store.isLoading)
                    store.cancel()
                    if isTaskCancelled { loading.cancel() }
                    release.signal()
                    #expect(try await writing.value == false)
                    let error = await #expect(throws: ISO.`9075`.`3`.Error.self) { _ = try await loading.value } as ISO.`9075`.`3`.Error?
                    #expect(error.flatMap(SQLite.Error.Code.init) == .interrupt)
                    #expect(store.value == ["kept"])
                    #expect(store.failure == nil)
                    #expect(!store.isLoading)
                }
            }

            @Test func `a commit that overtakes the first fetch is what later answers are compared with`() async throws {
                let database = try await reminders(file: true)
                let store = SQLite.Observed.Store(value: [], Overtaken(database: database), database: database)
                #expect(store.value == ["Groceries"])
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql(#"DELETE FROM "reminder" WHERE "title" = 'Overtaking'"#).execute(connection)
                }
                #expect(store.value == ["Groceries"])
                try await insert("Taxes", into: database)
                #expect(store.value == ["Groceries", "Taxes"])
            }

            private static func tracked(_ read: () -> Void) -> Changed {
                let changed = Changed()
                withObservationTracking(read) { changed.tell() }
                return changed
            }

            @Test func `a reader of the value, the failure or the loading state is told of its change, and of no other`() async throws {
                let database = try await reminders()
                let store = SQLite.Observed.Store(value: [], Titles(), database: database)
                let value = Self.tracked { _ = store.value }
                try await insert("Taxes", into: database)
                #expect(value.isTold)
                let failing = Self.tracked { _ = store.failure }
                let kept = Self.tracked { _ = store.value }
                let loading = Self.tracked { _ = store.isLoading }
                await #expect(throws: ISO.`9075`.`3`.Error.self) { try await store.load(Late(), database: database) }
                #expect(failing.isTold)
                #expect(loading.isTold)
                #expect(!kept.isTold)
            }

            @Test func `cancelling the subscription's task ends the observation`() async throws {
                let database = try await reminders()
                let store = SQLite.Observed.Store<[String]>(value: [])
                let subscription = try await store.load(Titles(), database: database)
                let following = Task.immediate { @MainActor in try await subscription.task }
                try await insert("Early", into: database)
                #expect(store.value == ["Early", "Groceries"])
                following.cancel()
                await #expect(throws: ISO.`9075`.`3`.Error.self) { try await following.value }
                try await insert("Late", into: database)
                #expect(store.value == ["Early", "Groceries"])
            }

            @Test func `cancelling the subscription ends its task and the observation`() async throws {
                let database = try await reminders()
                let store = SQLite.Observed.Store<[String]>(value: [])
                let subscription = try await store.load(Titles(), database: database)
                let following = Task.immediate { @MainActor in try await subscription.task }
                subscription.cancel()
                await #expect(throws: ISO.`9075`.`3`.Error.self) { try await following.value }
                try await insert("Late", into: database)
                #expect(store.value == ["Groceries"])
            }

            @Test func `a store that is let go frees its request, with no commit after it`() async throws {
                let database = try await reminders()
                let (freed, signal) = AsyncStream<Void>.makeStream()
                do {
                    let store = SQLite.Observed.Store(value: [], Freed(signal), database: database)
                    #expect(store.value == ["Groceries"])
                }
                var count = 0
                for await _ in freed { count += 1 }
                #expect(count == 0)
            }

            #if canImport(SwiftUI)
                @Test func `an animated store holds each change when its write returns`() async throws {
                    let database = try await reminders()
                    let store = SQLite.Observed.Store(value: [], Titles(), database: database, scheduling: .animation(.default))
                    #expect(store.value == ["Groceries"])
                    try await insert("Dentist", into: database)
                    #expect(store.value == ["Dentist", "Groceries"])
                }
            #endif
        }
    #endif

    #if Observation
        extension `SQLite.Observed.Store Tests` {
            @Test func `a fetched value of a request reads it`() async throws {
                let database = try await reminders()
                let fetched = SQLite.Fetch(wrappedValue: [], Titles(), database: database)
                #expect(fetched.wrappedValue == ["Groceries"])
            }

            @Test func `a store that is let go is released`() async throws {
                let database = try await reminders()
                weak var released: SQLite.Observed.Store<[String]>?
                do {
                    let store = SQLite.Observed.Store(value: [], Titles(), database: database)
                    released = store
                    #expect(released != nil)
                }
                #expect(released == nil)
            }
        }
    #endif
#endif
