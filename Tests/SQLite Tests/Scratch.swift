import Foundation
import ISO_9075_Call_Level_Interface
import Path
import SQLite

/// A place for a test's database file.
enum Scratch {
    /// A path, in a folder of its own, at which no database exists yet. A folder that cannot be made is a
    /// connection that cannot be opened.
    static func path(_ name: String = "store.sqlite") throws(ISO.`9075`.Error) -> Path::Path {
        do {
            let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            return try Path::Path(validating: folder.appending(path: name).path(percentEncoded: false))
        } catch {
            throw .connection("no scratch folder: \(error)")
        }
    }

    /// A database in memory, or with a file at a path of its own; what opening it throws as the call-level interface's
    /// error.
    static func database(
        file: Bool = false,
        configuration: SQLite.Configuration = SQLite.Configuration()
    ) throws(ISO.`9075`.Error) -> SQLite.Database {
        if file { return try database(at: path(), configuration: configuration) }
        do throws(SQLite.Error) {
            return try SQLite.Database(configuration: configuration)
        } catch {
            throw ISO.`9075`.Error(error)
        }
    }

    /// The database at `path`; what opening it throws as the call-level interface's error.
    static func database(
        at path: Path::Path,
        configuration: SQLite.Configuration = SQLite.Configuration()
    ) throws(ISO.`9075`.Error) -> SQLite.Database {
        do throws(SQLite.Error) {
            return try SQLite.Database(path: path, configuration: configuration)
        } catch {
            throw ISO.`9075`.Error(error)
        }
    }
}
