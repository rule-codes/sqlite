public import ISO_9075_Foundation
import SQL
import Time

extension SQLite {
    /// A list of SQLite date and time modifiers, such as `'+1 days'` or `'start of month'`.
    @dynamicMemberLookup
    public struct Modifier: Sendable {
        var fragments: [ISO.`9075`.Fragment] = []
    }
}

extension SQLite.Modifier {
    public static func years(_ count: some BinaryInteger) -> Self { Self().years(count) }

    public static func years(_ count: some BinaryInteger, _ overflow: Overflow) -> Self {
        Self().years(count, overflow)
    }

    public static func months(_ count: some BinaryInteger) -> Self { Self().months(count) }

    public static func months(_ count: some BinaryInteger, _ overflow: Overflow) -> Self {
        Self().months(count, overflow)
    }

    public static func days(_ count: some BinaryInteger) -> Self { Self().days(count) }

    public static func hours(_ count: some BinaryInteger) -> Self { Self().hours(count) }

    public static func minutes(_ count: some BinaryInteger) -> Self { Self().minutes(count) }

    public static func seconds(_ count: Double) -> Self { Self().seconds(count) }

    public static func milliseconds(_ count: some BinaryInteger) -> Self { Self().milliseconds(count) }

    /// The modifier that moves a time back to the start of its day, month or year.
    public static func start(of unit: Unit) -> Self { Self().start(of: unit) }

    public static func weekday(_ day: some BinaryInteger) -> Self { Self().weekday(day) }

    public func years(_ count: some BinaryInteger) -> Self { appending("'\(raw: String(count)) years'") }

    public func years(_ count: some BinaryInteger, _ overflow: Overflow) -> Self {
        years(count).appending(overflow.fragment)
    }

    public func months(_ count: some BinaryInteger) -> Self { appending("'\(raw: String(count)) months'") }

    public func months(_ count: some BinaryInteger, _ overflow: Overflow) -> Self {
        months(count).appending(overflow.fragment)
    }

    public func days(_ count: some BinaryInteger) -> Self { appending("'\(raw: String(count)) days'") }

    public func hours(_ count: some BinaryInteger) -> Self { appending("'\(raw: String(count)) hours'") }

    public func minutes(_ count: some BinaryInteger) -> Self { appending("'\(raw: String(count)) minutes'") }

    public func seconds(_ count: Double) -> Self {
        precondition(count.isFinite, "Cannot convert a non-finite number of seconds to a modifier")
        return appending("'\(raw: count) seconds'")
    }

    public func milliseconds(_ count: some BinaryInteger) -> Self {
        let count = Int(count)
        let sign = count < 0 ? "-" : ""
        let fraction = String(count.magnitude % 1000 + 1000).dropFirst()
        return appending("'\(raw: sign)\(raw: count.magnitude / 1000).\(raw: fraction) seconds'")
    }

    /// Appends the modifier that moves a time back to the start of its day, month or year.
    public func start(of unit: Unit) -> Self { appending("'start of \(raw: unit.name)'") }

    public func weekday(_ day: some BinaryInteger) -> Self { appending("'weekday \(raw: String(day))'") }

    public subscript(dynamicMember keyPath: KeyPath<Self.Type, Self>) -> Self {
        Self(fragments: fragments + Self.self[keyPath: keyPath].fragments)
    }

    private func appending(_ fragment: ISO.`9075`.Fragment) -> Self {
        Self(fragments: fragments + [fragment])
    }
}
