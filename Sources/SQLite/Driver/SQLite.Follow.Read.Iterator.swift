#if SQL
    public import ISO_9075_3
    internal import SQL
    public import SQLite_SQL

    extension SQLite.Follow.Read {
        @frozen public struct Iterator: AsyncIteratorProtocol {
            let token: Token
        }
    }

    extension SQLite.Follow.Read.Iterator {
        public mutating func next() async throws(ISO.`9075`.`3`.Error) -> Value? {
            try await token.subscription.next(isolation: #isolation)?.get()
        }

        public mutating func next(isolation actor: isolated (any Actor)?) async throws(ISO.`9075`.`3`.Error) -> Value? {
            try await token.subscription.next(isolation: actor)?.get()
        }
    }
#endif
