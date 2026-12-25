#if SQL
    import Foundation
    import ISO_9075_3
    import Path
    import SQLite
    import SQLite_SQL

    enum Scratch {
        static func path(_ name: String = "store.sqlite") throws(ISO.`9075`.`3`.Error) -> Path::Path {
            do {
                let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                return try Path::Path(validating: folder.appending(path: name).path(percentEncoded: false))
            } catch {
                throw .connection("no scratch folder: \(error)")
            }
        }

        static func database(
            file: Bool = false,
            configuration: SQLite.Configuration = SQLite.Configuration()
        ) throws(ISO.`9075`.`3`.Error) -> SQLite.Database {
            if file { return try database(at: path(), configuration: configuration) }
            do throws(SQLite.Error) {
                return try SQLite.Database(configuration: configuration)
            } catch {
                throw ISO.`9075`.`3`.Error(error)
            }
        }

        static func database(
            at path: Path::Path,
            configuration: SQLite.Configuration = SQLite.Configuration()
        ) throws(ISO.`9075`.`3`.Error) -> SQLite.Database {
            do throws(SQLite.Error) {
                return try SQLite.Database(path: path, configuration: configuration)
            } catch {
                throw ISO.`9075`.`3`.Error(error)
            }
        }
    }
#endif
