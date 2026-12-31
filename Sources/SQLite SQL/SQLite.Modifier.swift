#if SQL
    public import ISO_9075_2
    import SQL
    import Time

    extension SQLite {
        @dynamicMemberLookup
        @frozen public struct Modifier {
            @usableFromInline
            internal var fragments: [ISO.`9075`.`2`.Fragment]

            @usableFromInline
            internal init(fragments: [ISO.`9075`.`2`.Fragment] = []) {
                self.fragments = fragments
            }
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
            guard count.isFinite else {
                return appending("\(ISO.`9075`.`2`.Value.invalid(ISO.`9075`.`2`.Value.Failure("\(count) is no number of seconds")))")
            }
            return appending("'\(raw: count) seconds'")
        }

        public func milliseconds(_ count: some BinaryInteger) -> Self {
            let sign = count < 0 ? "-" : ""
            let (seconds, rest) = Self.thousands(of: count.magnitude)
            let fraction = String(Int(truncatingIfNeeded: rest) &+ 1000).dropFirst()
            return appending("'\(raw: sign)\(raw: String(seconds)).\(raw: fraction) seconds'")
        }

        private static func thousands<Count: BinaryInteger>(of count: Count) -> (quotient: Count, remainder: Count) {
            guard let thousand = Count(exactly: 1000) else { return (0, count) }
            return count.quotientAndRemainder(dividingBy: thousand)
        }

        public func start(of unit: Unit) -> Self { appending("'start of \(raw: unit.name)'") }

        public func weekday(_ day: some BinaryInteger) -> Self { appending("'weekday \(raw: String(day))'") }

        public subscript(dynamicMember keyPath: KeyPath<Self.Type, Self>) -> Self {
            Self(fragments: fragments + Self.self[keyPath: keyPath].fragments)
        }

        private func appending(_ fragment: ISO.`9075`.`2`.Fragment) -> Self {
            Self(fragments: fragments + [fragment])
        }
    }

    extension SQLite.Modifier: Swift.Equatable {}
    extension SQLite.Modifier: Swift.Hashable {}
#endif
