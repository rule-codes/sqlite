import SQLite_SQL

extension SQLite {
    /// The rows of a statement in sections: each ``Section`` holds the rows of one name.
    public struct Sections<Element, SectionName: Hashable> {
        private(set) var elements: [Element]

        /// The sections' names, in the order each first appears in the rows.
        public private(set) var names: [SectionName]
        /// The indices of each section's elements, in the order of `names`.
        private var elementIndices: [ElementIndices]
        private var sectionIndexByName: [SectionName: Int]

        public init() {
            elements = []
            names = []
            elementIndices = []
            sectionIndexByName = [:]
        }

        init(elements: [Element], sectionName: SectionName) {
            self.elements = elements
            names = elements.isEmpty ? [] : [sectionName]
            elementIndices = elements.isEmpty ? [] : [ElementIndices(range: elements.indices)]
            sectionIndexByName = elements.isEmpty ? [:] : [sectionName: 0]
        }

        /// The rows of a sectioned statement, each with the name of its section: a section is every row of one name,
        /// in the rows' order, and the sections are in the order their names first appear.
        init(sectioned rows: some Swift.Sequence<(Element, SectionName)>) {
            self.init()
            var elements: [Element] = []
            for (element, name) in rows {
                let index = elements.count
                if let section = sectionIndexByName[name] {
                    elementIndices[section].append(index)
                } else {
                    sectionIndexByName[name] = names.count
                    names.append(name)
                    elementIndices.append(ElementIndices(range: index..<index + 1))
                }
                elements.append(element)
            }
            self.elements = elements
        }
    }
}

extension SQLite.Sections {
    public subscript(sectionName name: SectionName) -> Section? {
        sectionIndexByName[name].map { self[$0] }
    }

    public func contains(sectionName name: SectionName) -> Bool {
        sectionIndexByName[name] != nil
    }

    public func index(ofSectionNamed name: SectionName) -> Index? {
        sectionIndexByName[name]
    }
}

extension SQLite.Sections: RandomAccessCollection {
    /// A section's position: its place among the sections, from zero.
    public typealias Index = Int

    public var startIndex: Index { 0 }

    public var endIndex: Index { names.count }

    public subscript(position: Index) -> Section {
        Section(name: names[position], base: elements, elementIndices: elementIndices[position])
    }
}

extension SQLite.Sections: Sendable where Element: Sendable, SectionName: Sendable {}

extension SQLite.Sections: Equatable where Element: Equatable {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.elementsEqual(rhs)
    }
}

extension SQLite.Sections {
    @available(*, deprecated, renamed: "names")
    public var sectionNames: [SectionName] { names }
}

extension SQLite {
    @available(*, deprecated, renamed: "SQLite.Sections")
    public typealias ResultsSectionCollection<Element, SectionName: Hashable> = SQLite.Sections<Element, SectionName>

    @available(*, deprecated, renamed: "SQLite.Sections.Section")
    public typealias ResultsSection<Element, SectionName: Hashable> = SQLite.Sections<Element, SectionName>.Section
}
