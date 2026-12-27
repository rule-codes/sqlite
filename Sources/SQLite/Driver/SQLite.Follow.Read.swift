#if SQL
    public import ISO_9075_3
    public import SQL
    public import SQLite_SQL

    extension SQLite.Follow {
        @frozen public struct Read<Value: Sendable>: AsyncSequence {
            let token: Token
        }
    }

    extension SQLite.Follow.Read {
        public typealias Element = Value
        public typealias Failure = ISO.`9075`.`3`.Error

        public func makeAsyncIterator() -> Iterator { Iterator(token: token) }
    }

    extension SQLite.Database {
        public func observe<Value: Equatable & Sendable>(
            isolation: isolated any Actor = #isolation,
            _ body: @escaping @Sendable (borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Value
        ) async throws(ISO.`9075`.`3`.Error) -> SQLite.Follow.Read<Value> {
            try await follow(isolation: isolation, same: { $0 == $1 }, body)
        }

        func follow<Value: Sendable>(
            isolation: isolated any Actor = #isolation,
            same: (@Sendable (Value, Value) -> Bool)?,
            _ body: @escaping @Sendable (borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Value
        ) async throws(ISO.`9075`.`3`.Error) -> SQLite.Follow.Read<Value> {
            let hub = hub
            let listener: any Actor = isolation
            let subscription: SQLite.Subscription<Value>
            do throws(ISO.`9075`.`3`.Failure<ISO.`9075`.`3`.Error>) {
                subscription = try await writer.run(.guardedRead) {
                    (connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> SQLite.Subscription<Value> in
                    let (first, region) = try connection.measure(body)
                    let subscription = SQLite.Subscription(
                        isolation: listener,
                        first: first,
                        region: region,
                        same: same,
                        body: body
                    )
                    hub.add(subscription)
                    return subscription
                }
            } catch {
                throw error.error
            }
            return SQLite.Follow.Read(token: SQLite.Follow.Read.Token(subscription, hub: hub))
        }
    }

    extension SQLite.Database {
        func following<Value: Sendable>(
            isolation: isolated any Actor = #isolation,
            same: (@Sendable (Value, Value) -> Bool)?,
            _ body: @escaping @Sendable (borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Value
        ) async throws(ISO.`9075`.`3`.Error) -> (first: Value, later: SQLite.Follow.Read<Value>) {
            let hub = hub
            let listener: any Actor = isolation
            let registered: Registered<Value>
            do throws(ISO.`9075`.`3`.Failure<ISO.`9075`.`3`.Error>) {
                registered = try await writer.run(.guardedRead) {
                    (connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Registered<Value> in
                    try Registered(hub: hub, listener: listener, same: same, body: body, on: connection)
                }
            } catch {
                throw error.error
            }
            return (registered.first, SQLite.Follow.Read(token: SQLite.Follow.Read.Token(registered.subscription, hub: hub)))
        }

        func following<Value: Sendable>(
            on listener: some Actor,
            same: (@Sendable (Value, Value) -> Bool)?,
            _ body: @escaping @Sendable (borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Value
        ) throws(ISO.`9075`.`3`.Error) -> (first: Value, later: SQLite.Follow.Read<Value>) {
            let hub = hub
            if let readers {
                let subscription = SQLite.Subscription(
                    isolation: listener,
                    first: nil,
                    region: SQLite.Region(everything: true),
                    yieldsFirst: false,
                    pulled: true,
                    same: same,
                    body: body
                )
                hub.add(subscription)
                let token = SQLite.Follow.Read.Token(subscription, hub: hub)
                let lease: SQLite.Readers.Reader
                do throws(SQLite.Error) {
                    lease = try readers.lease()
                } catch {
                    throw ISO.`9075`.`3`.Error(error)
                }
                defer { readers.release(lease) }
                let (first, region): (Value, SQLite.Region)
                do throws(ISO.`9075`.`3`.Failure<ISO.`9075`.`3`.Error>) {
                    (first, region) = try lease.worker.slot.run(.read) {
                        (connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> (Value, SQLite.Region) in
                        try connection.measure(body)
                    }
                } catch {
                    throw error.error
                }
                subscription.seed(first, region: region)
                return (first, SQLite.Follow.Read(token: token))
            }
            let registered: Registered<Value>
            do throws(ISO.`9075`.`3`.Failure<ISO.`9075`.`3`.Error>) {
                registered = try writer.slot.run(.guardedRead) {
                    (connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Registered<Value> in
                    try Registered(hub: hub, listener: listener, same: same, body: body, on: connection)
                }
            } catch {
                throw error.error
            }
            return (registered.first, SQLite.Follow.Read(token: SQLite.Follow.Read.Token(registered.subscription, hub: hub)))
        }
    }

    extension SQLite.Database {
        public func commits(to tables: [String]? = nil) -> AsyncStream<Void> {
            if let tables, tables.isEmpty { return AsyncStream { $0.finish() } }
            let listener = SQLite.Listener()
            let subscription = SQLite.Subscription<Void>(
                isolation: listener,
                first: (),
                region: SQLite.Region(tables: Set(tables ?? [])),
                yieldsFirst: false,
                pulled: true,
                measures: false,
                same: nil,
                body: { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in }
            )
            hub.add(subscription)
            let lease = SQLite.Follow.Read<Void>.Lease(subscription, hub: hub)
            return AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
                let task = Task { await listener.forward(lease, into: continuation) }
                continuation.onTermination = { _ in task.cancel() }
            }
        }
    }

    extension SQLite.Database: SQL.Follow.Database {
        public func follow<Value: Equatable & Sendable>(
            on isolation: isolated any Actor,
            _ body: @escaping @Sendable (borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Value
        ) async throws(ISO.`9075`.`3`.Error) -> SQL.Follow.Read<Value> {
            let lease = try await follow(isolation: isolation, same: { $0 == $1 }, body).token.lease
            return SQL.Follow.Read { (actor: isolated (any Actor)?) async throws(ISO.`9075`.`3`.Error) -> Value? in
                try await lease.subscription.next(isolation: actor)?.get()
            }
        }
    }

    extension SQLite.Connection {
        func measure<Value>(
            _ body: (borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Value
        ) throws(ISO.`9075`.`3`.Error) -> (value: Value, region: SQLite.Region) {
            let core = core
            let (result, region): (Result<Value, ISO.`9075`.`3`.Error>, SQLite.Region) = core.measure {
                do throws(ISO.`9075`.`3`.Error) {
                    return .success(try body(SQLite.Connection(core)))
                } catch {
                    return .failure(error)
                }
            }
            return (try result.get(), region)
        }
    }
#endif
