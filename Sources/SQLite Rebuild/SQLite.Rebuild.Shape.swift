#if SQL
    internal import SQLite
    internal import SQLite_SQL

    extension SQLite.Rebuild {
        struct Shape: Sendable {
            let columns: [SQLite.Rebuild.Column]

            let withoutRowID: Bool

            let alias: String?
        }
    }

    extension SQLite.Rebuild.Shape {
        var names: Set<String> { Set(columns.map(\.name.folded)) }

        func column(_ name: String) -> SQLite.Rebuild.Column? {
            columns.first { $0.name.folded == name.folded }
        }

        var rowID: String? {
            let names = names
            return ["rowid", "_rowid_", "oid"].first { !names.contains($0) }
        }
    }
#endif
