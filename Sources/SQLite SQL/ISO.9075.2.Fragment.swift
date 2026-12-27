#if SQL
    package import ISO_9075_2
    import SQL

    extension ISO.`9075`.`2`.Fragment {
        package func compiled(statementType: String) -> Self {
            do throws(ISO.`9075`.`2`.Value.Failure) {
                return Self(try SQLite().inline(self))
            } catch {
                let failure = ISO.`9075`.`2`.Value.Failure("A '\(statementType)' statement cannot inline \(error.description)")
                return "\(ISO.`9075`.`2`.Value.invalid(failure))"
            }
        }
    }

    extension ISO.`9075`.`2`.Fragment {
        static func jsonEncoded<V: SQL.Query.Representable>(
            _ value: some SQL.Query.Expression<V>
        ) -> ISO.`9075`.`2`.Fragment {
            V._queryFragment(jsonEncoding: value.argumentFragment)
        }

        static func jsonArguments<Root, Context, Member>(
            _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, Root>, SQLite.JSON.Path<Context, Member>>,
            appending suffix: String = ""
        ) -> ISO.`9075`.`2`.Fragment {
            "\(text: SQLite.JSON.Path()[keyPath: path].pathString + suffix)"
        }

        static func jsonArguments<Root, Context, Member>(
            _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, Root>, SQLite.JSON.Path<Context, Member>>,
            appending suffix: String = "",
            _ value: ISO.`9075`.`2`.Fragment
        ) -> ISO.`9075`.`2`.Fragment {
            "\(text: SQLite.JSON.Path()[keyPath: path].pathString + suffix), \(value)"
        }
    }
#endif
