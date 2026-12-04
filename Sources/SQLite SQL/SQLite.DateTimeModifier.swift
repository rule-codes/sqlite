public import ISO_9075_Foundation
public import SQL
public import Time

extension SQLite {
    @dynamicMemberLookup
    public struct DateTimeModifier: Sendable {
        var fragments: [ISO.`9075`.Fragment] = []
    }
}

extension SQLite.DateTimeModifier {
    public static func years(_ count: Int) -> Self { Self().years(count) }

    public static func years(_ count: Int, _ overflow: Overflow) -> Self {
        Self().years(count, overflow)
    }

    public static func months(_ count: Int) -> Self { Self().months(count) }

    public static func months(_ count: Int, _ overflow: Overflow) -> Self {
        Self().months(count, overflow)
    }

    public static func days(_ count: Int) -> Self { Self().days(count) }

    public static func hours(_ count: Int) -> Self { Self().hours(count) }

    public static func minutes(_ count: Int) -> Self { Self().minutes(count) }

    public static func seconds(_ count: Double) -> Self { Self().seconds(count) }

    public static func milliseconds(_ count: Int) -> Self { Self().milliseconds(count) }

    public static var startOfDay: Self { Self().startOfDay }

    public static var startOfMonth: Self { Self().startOfMonth }

    public static var startOfYear: Self { Self().startOfYear }

    public static func weekday(_ day: Int) -> Self { Self().weekday(day) }

    public func years(_ count: Int) -> Self { appending("'\(raw: count) years'") }

    public func years(_ count: Int, _ overflow: Overflow) -> Self {
        years(count).appending(overflow.fragment)
    }

    public func months(_ count: Int) -> Self { appending("'\(raw: count) months'") }

    public func months(_ count: Int, _ overflow: Overflow) -> Self {
        months(count).appending(overflow.fragment)
    }

    public func days(_ count: Int) -> Self { appending("'\(raw: count) days'") }

    public func hours(_ count: Int) -> Self { appending("'\(raw: count) hours'") }

    public func minutes(_ count: Int) -> Self { appending("'\(raw: count) minutes'") }

    public func seconds(_ count: Double) -> Self {
        precondition(count.isFinite, "Cannot convert a non-finite number of seconds to a modifier")
        return appending("'\(raw: count) seconds'")
    }

    public func milliseconds(_ count: Int) -> Self {
        let sign = count < 0 ? "-" : ""
        let fraction = String(count.magnitude % 1000 + 1000).dropFirst()
        return appending("'\(raw: sign)\(raw: count.magnitude / 1000).\(raw: fraction) seconds'")
    }

    public var startOfDay: Self { appending("'start of day'") }

    public var startOfMonth: Self { appending("'start of month'") }

    public var startOfYear: Self { appending("'start of year'") }

    public func weekday(_ day: Int) -> Self { appending("'weekday \(raw: day)'") }

    public subscript(dynamicMember keyPath: KeyPath<Self.Type, Self>) -> Self {
        Self(fragments: fragments + Self.self[keyPath: keyPath].fragments)
    }

    private func appending(_ fragment: ISO.`9075`.Fragment) -> Self {
        Self(fragments: fragments + [fragment])
    }
}
