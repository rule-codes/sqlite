#if SQL
    import ISO_9075_3
    import SQL
    import SQLite
    import SQLite_SQL

    actor Listener {
        var last = -1
    }

    extension Listener {
        func listen(to database: SQLite.Database, counting runs: Runs, started: AsyncStream<Void>.Continuation) async throws(ISO.`9075`.`3`.Error) {
            let answers = try await database.observe { connection throws(ISO.`9075`.`3`.Error) -> Int in
                runs.add()
                return try SQL.Expression("SELECT count(*) FROM followed" as ISO.`9075`.`2`.Fragment, as: Int.self).fetch.one(connection) ?? -1
            }
            started.yield()
            for try await answer in answers { last = answer }
        }
    }
#endif
