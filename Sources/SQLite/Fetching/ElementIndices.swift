import SQLite_SQL

@usableFromInline
package struct ElementIndices: Sendable {
    var range: Range<Int>
    var overflow: [Int] = []
}

extension ElementIndices {
    var count: Int {
        range.count + overflow.count
    }

    subscript(position: Int) -> Int {
        position < range.count
            ? range.lowerBound + position
            : overflow[position - range.count]
    }

    mutating func append(_ index: Int) {
        if index == range.upperBound {
            range = range.lowerBound..<index + 1
        } else {
            overflow.append(index)
        }
    }
}
