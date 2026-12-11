extension SQLite.Configuration {
    @frozen public enum Checkpoint: Sendable, Equatable {
        case automatic(pages: Int)

        case concurrent(pages: Int, limit: Int)
    }
}
