public import Order
public import SQL
public import SQLite_SQL
internal import SQLite_Shims

extension SQLite.Connection {
    /// Adds `collation` to this connection. Call it from ``SQLite/Configuration/prepare(_:)`` to have it on
    /// every connection.
    public func add(collation: some SQLite_SQL::SQLite.DatabaseCollation) {
        core.add(collation: collation)
    }

    public func remove(collation: some SQLite_SQL::SQLite.DatabaseCollation) {
        core.remove(collation: collation)
    }
}

extension SQLite.Connection.Core {
    func add(collation: some SQLite_SQL::SQLite.DatabaseCollation) {
        unsafe sqlite3_create_collation_v2(
            pointer,
            collation.name,
            SQLITE_UTF8,
            Unmanaged.passRetained(DatabaseCollationDefinition(collation)).toOpaque(),
            { context, lhsCount, lhs, rhsCount, rhs in
                guard let context = unsafe context else { return 0 }
                switch unsafe Unmanaged<DatabaseCollationDefinition>
                    .fromOpaque(context)
                    .takeUnretainedValue()
                    .collation
                    .compare(
                        UnsafeRawBufferPointer(start: lhs, count: Int(lhsCount)),
                        UnsafeRawBufferPointer(start: rhs, count: Int(rhsCount))
                    )
                {
                case .less: return -1
                case .equal: return 0
                case .greater: return 1
                }
            },
            { context in
                guard let context = unsafe context else { return }
                unsafe Unmanaged<DatabaseCollationDefinition>.fromOpaque(context).release()
            }
        )
    }
    func remove(collation: some SQLite_SQL::SQLite.DatabaseCollation) {
        unsafe sqlite3_create_collation_v2(
            pointer,
            collation.name,
            SQLITE_UTF8,
            nil,
            nil,
            nil
        )
    }
}

extension SQL.Collation where Self == SQLite.Canonical {
    public static var canonical: Self { Self() }
}

extension SQLite {
    /// The collation that orders text by its Unicode canonical equivalence: `canonical` in SQL.
    nonisolated public struct Canonical: SQLite_SQL::SQLite.DatabaseCollation, Sendable {
        public init() {}
    }
}

extension SQLite {
    @available(*, deprecated, renamed: "SQLite.Canonical")
    public typealias CanonicalCollation = SQLite.Canonical
}

extension SQLite.Canonical {
    public var name: String { "canonical" }

    public func compare(
        _ lhs: UnsafeRawBufferPointer,
        _ rhs: UnsafeRawBufferPointer
    ) -> Order.Comparison {
        do {
            let lhsSpan = unsafe try UTF8Span(validating: lhs.assumingMemoryBound(to: UInt8.self).span)
            let rhsSpan = unsafe try UTF8Span(validating: rhs.assumingMemoryBound(to: UInt8.self).span)
            return lhsSpan.isCanonicallyLessThan(rhsSpan) ? .less : rhsSpan.isCanonicallyLessThan(lhsSpan) ? .greater : .equal
        } catch {
            return unsafe lhs.elementsEqual(rhs) ? .equal : lhs.lexicographicallyPrecedes(rhs) ? .less : .greater
        }
    }
}

private final class DatabaseCollationDefinition {
    let collation: any SQLite_SQL::SQLite.DatabaseCollation
    init(_ collation: some SQLite_SQL::SQLite.DatabaseCollation) {
        self.collation = collation
    }
}
