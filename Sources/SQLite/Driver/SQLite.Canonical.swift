#if SQL
    public import Order
    public import SQL
    public import SQLite_SQL
    internal import SQLite_Shims

    extension SQLite.Connection {
        public func add(collation: some SQLite_SQL::SQLite.Collation) {
            core.add(collation: collation)
        }

        public func remove(collation: some SQLite_SQL::SQLite.Collation) {
            core.remove(collation: collation)
        }
    }

    extension SQLite.Connection.Core {
        func add(collation: some SQLite_SQL::SQLite.Collation) {
            unsafe sqlite3_create_collation_v2(
                pointer,
                collation.name,
                SQLITE_UTF8,
                Unmanaged.passRetained(DatabaseCollationDefinition(collation)).toOpaque(),
                { context, lhsCount, lhs, rhsCount, rhs in
                    guard let context = unsafe context else { return 0 }
                    let left = unsafe UnsafeRawBufferPointer(start: lhs, count: Int(lhsCount))
                    let right = unsafe UnsafeRawBufferPointer(start: rhs, count: Int(rhsCount))
                    switch unsafe Unmanaged<DatabaseCollationDefinition>
                        .fromOpaque(context)
                        .takeUnretainedValue()
                        .collation
                        .compare(left.bytes, right.bytes)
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
        func remove(collation: some SQLite_SQL::SQLite.Collation) {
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
        @frozen nonisolated public struct Canonical: SQLite_SQL::SQLite.Collation, Sendable {
            public init() {}
        }
    }

    extension SQLite.Canonical {
        public var name: String { "canonical" }

        public func compare(_ lhs: RawSpan, _ rhs: RawSpan) -> Order.Comparison {
            lhs.withUnsafeBytes { lhs in
                rhs.withUnsafeBytes { rhs in
                    unsafe Self.compare(lhs, rhs)
                }
            }
        }

        private static func compare(_ lhs: UnsafeRawBufferPointer, _ rhs: UnsafeRawBufferPointer) -> Order.Comparison {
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
        let collation: any SQLite_SQL::SQLite.Collation
        init(_ collation: some SQLite_SQL::SQLite.Collation) {
            self.collation = collation
        }
    }
#endif
