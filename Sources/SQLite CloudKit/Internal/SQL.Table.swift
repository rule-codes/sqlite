#if SQL && CloudKit
    #if canImport(CloudKit)
        import CloudKit
        import SQL

        extension SQL::SQL.Table {
            var writableBindings: [(name: String, binding: ISO.`9075`.`2`.Value)] {
                zip(Self.Definition.all, _allFragments)
                    .filter { column, _ in column.isWritable }
                    .map { column, fragment in
                        let binding: ISO.`9075`.`2`.Value =
                            switch (fragment.segments.count, fragment.segments.first) {
                            case (1, .value(let value)?): value
                            case (1, .sql("NULL")?): .null
                            default: .invalid(ISO.`9075`.`2`.Value.Failure("\(column.name) is not a single value"))
                            }
                        return (column.name, binding)
                    }
            }
        }
    #endif
#endif
