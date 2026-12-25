#if SQL
    public import ISO_9075_2
    public import SQL
    import Time

    extension SQLite.Temporary {
        @frozen public struct Trigger<On: SQL.Table>: Sendable, SQL.Statement {
            let name: String?
            let existing: SQLite.Handling
            let operation: Operation
            let when: When
            let fileID: StaticString
            let line: UInt
            let column: UInt
        }
    }

    extension SQLite.Temporary.Trigger {
        public typealias From = Never
        public typealias Joins = ()
        public typealias QueryValue = ()

        public func drop(missing: SQLite.Handling = .rejected) -> some SQL.Statement<()> {
            var query: ISO.`9075`.`2`.Fragment = "DROP TRIGGER"
            if missing == .ignored {
                query.append(" IF EXISTS")
            }
            query.append(" \(triggerName)")
            return SQL.Expression(query)
        }

        public var query: ISO.`9075`.`2`.Fragment {
            var query: ISO.`9075`.`2`.Fragment = "CREATE TEMPORARY TRIGGER"
            if existing == .ignored {
                query.append(" IF NOT EXISTS")
            }
            query.append("\(.newline)\(triggerName.indented())")
            query.append("\(.newline)\(when.fragment) \(operation)")
            return query.compiled(statementType: "CREATE TEMPORARY TRIGGER")
        }

        private var triggerName: ISO.`9075`.`2`.Fragment {
            "\(quote: name ?? "\(operation.description)_on_\(On.primary.name)@\(fileID):\(line):\(column)")"
        }
    }

    @TaskLocal public var _isCreatingTemporaryTrigger = false
#endif
