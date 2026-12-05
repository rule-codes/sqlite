import SQLite_SQL

extension SQLite.Sections {
    /// The rows of one name, in the rows' order.
    public struct Section: Identifiable {
        public let name: SectionName

        private let base: [Element]
        private let elementIndices: ElementIndices

        init(name: SectionName, base: [Element], elementIndices: ElementIndices) {
            self.name = name
            self.base = base
            self.elementIndices = elementIndices
        }
    }
}

extension SQLite.Sections.Section {
    public var id: SectionName {
        name
    }
}

extension SQLite.Sections.Section: RandomAccessCollection {
    /// An element's position in its section, from zero.
    public typealias Index = Int

    public var startIndex: Index {
        0
    }

    public var endIndex: Index {
        elementIndices.count
    }

    public subscript(position: Index) -> Element {
        base[elementIndices[position]]
    }
}

extension SQLite.Sections.Section: Sendable where Element: Sendable, SectionName: Sendable {}

extension SQLite.Sections.Section: Equatable where Element: Equatable {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.name == rhs.name && lhs.elementsEqual(rhs)
    }
}
