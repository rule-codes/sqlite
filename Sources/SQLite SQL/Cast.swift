public import Byte
public import ISO_9075_Foundation
public import SQL

extension SQL.QueryExpression where QueryValue: SQL.QueryBindable {
    public func cast<Other: SQLite.ColumnType>(
        as _: Other.Type = Other.self
    ) -> some SQL.QueryExpression<Other> {
        Cast(base: self)
    }
}

extension SQL.QueryExpression where QueryValue: SQL.QueryBindable & _OptionalProtocol {
    public func cast<Other: _OptionalPromotable & SQLite.ColumnType>(
        as _: Other.Type = Other.self
    ) -> some SQL.QueryExpression<Other._Optionalized>
    where Other._Optionalized: SQLite.ColumnType {
        Cast(base: self)
    }

    @available(
        *,
        deprecated,
        message: "Cast optional to non-optional produces invalid query expression"
    )
    public func cast<Other: SQLite.ColumnType>(
        as _: Other.Type = Other.self
    ) -> some SQL.QueryExpression<Other> {
        Cast(base: self)
    }
}

extension SQL.QueryExpression where QueryValue: SQLite.ColumnType {
    @available(*, deprecated, message: "Cast to same query value type always succeeds")
    public func cast(
        as _: QueryValue.Type = QueryValue.self
    ) -> some SQL.QueryExpression<QueryValue> {
        self
    }
}

extension SQLite {
    public protocol ColumnType: SQL.QueryBindable {
        static var typeAffinity: SQLite.TypeAffinity { get }
    }
}

extension SQLite {
    public struct TypeAffinity: RawRepresentable, Sendable {
        public let rawValue: ISO.`9075`.Fragment

        public init(rawValue: ISO.`9075`.Fragment) {
            self.rawValue = rawValue
        }
    }
}

extension SQLite.TypeAffinity {
    public static let blob = Self(rawValue: "BLOB")
    public static let integer = Self(rawValue: "INTEGER")
    public static let numeric = Self(rawValue: "NUMERIC")
    public static let real = Self(rawValue: "REAL")
    public static let text = Self(rawValue: "TEXT")
}

extension SQLite.ColumnType where Self: BinaryInteger {
    public static var typeAffinity: SQLite.TypeAffinity { .integer }
}

extension Int: SQLite.ColumnType {}
extension Int8: SQLite.ColumnType {}
extension Int16: SQLite.ColumnType {}
extension Int32: SQLite.ColumnType {}
extension Int64: SQLite.ColumnType {}

extension UInt8: SQLite.ColumnType {}
extension UInt16: SQLite.ColumnType {}
extension UInt32: SQLite.ColumnType {}

extension SQLite.ColumnType where Self: FloatingPoint {
    public static var typeAffinity: SQLite.TypeAffinity { .real }
}

extension Double: SQLite.ColumnType {}
extension Float: SQLite.ColumnType {}

extension Bool: SQLite.ColumnType {
    public static var typeAffinity: SQLite.TypeAffinity { Int.typeAffinity }
}

extension String: SQLite.ColumnType {
    public static var typeAffinity: SQLite.TypeAffinity { .text }
}

extension [Byte]: SQLite.ColumnType {
    public static var typeAffinity: SQLite.TypeAffinity { .blob }
}

extension Optional: SQLite.ColumnType where Wrapped: SQLite.ColumnType {
    public static var typeAffinity: SQLite.TypeAffinity { Wrapped.typeAffinity }
}

private struct Cast<QueryValue: SQLite.ColumnType, Base: SQL.QueryExpression>: SQL.QueryExpression {
    let base: Base
}

extension Cast {
    var queryFragment: ISO.`9075`.Fragment {
        "CAST(\(base.queryFragment) AS \(QueryValue.typeAffinity.rawValue))"
    }
}

extension RawRepresentable where RawValue: SQLite.ColumnType {
    public static var typeAffinity: SQLite.TypeAffinity { RawValue.typeAffinity }
}

extension SQLite.JSONRepresentation: SQLite.ColumnType {
    public static var typeAffinity: SQLite.TypeAffinity {
        .text
    }
}

#if Tagged
    public import Tagged

    extension Tagged: SQLite.ColumnType where Tag: ~Copyable & ~Escapable, Underlying: SQLite.ColumnType {
        public static var typeAffinity: SQLite.TypeAffinity {
            Underlying.typeAffinity
        }
    }
#endif
