// swift-linter:disable:next unconditional unchecked sendable
// REASON: the rows of any statement pass here, Sendable or not; the SAFETY line says why that is sound.
// SAFETY: rows on their way out of a read's body. The compiler does not see that the rows a read's body decodes are made there and share nothing
// with the connection, because `fetch.all` does not return them as `sending`. Each row is new, and only the caller reads them.
struct Carried<Row>: @unchecked Sendable {
    let rows: [Row]

    init(_ rows: [Row]) {
        self.rows = rows
    }
}
