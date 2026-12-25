#if SQL && CloudKit
    #if canImport(CloudKit)
        import SQLite_CloudKit
        import SQLite_SQL

        extension SQLite.Sync.Engine.Mock.Engine.State.Pending {
            struct Queue<Element: Hashable> {
                private(set) var elements: [Element] = []
                private var members: Set<Element> = []
            }
        }

        extension SQLite.Sync.Engine.Mock.Engine.State.Pending.Queue {
            mutating func merge(_ added: [Element]) {
                for element in added where members.insert(element).inserted {
                    elements.append(element)
                }
            }

            mutating func subtract(_ removed: [Element]) {
                let removed = members.intersection(removed)
                guard !removed.isEmpty
                else { return }
                members.subtract(removed)
                elements.removeAll { removed.contains($0) }
            }

            mutating func removeAll() {
                elements.removeAll()
                members.removeAll()
            }
        }
    #endif
#endif
