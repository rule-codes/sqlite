import SQLite_SQL

extension SQLite {
    public struct ResultsSection<Element, SectionName: Hashable>: Identifiable {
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

extension SQLite.ResultsSection {
    public var id: SectionName {
        name
    }
}

extension SQLite.ResultsSection: RandomAccessCollection {
    public var startIndex: Int {
        0
    }

    public var endIndex: Int {
        elementIndices.count
    }

    public subscript(position: Int) -> Element {
        base[elementIndices[position]]
    }
}

extension SQLite.ResultsSection: Sendable where Element: Sendable, SectionName: Sendable {}

extension SQLite.ResultsSection: Equatable where Element: Equatable {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.name == rhs.name && lhs.elementsEqual(rhs)
    }
}
