package import ISO_9075_Foundation
import SQL

extension ISO.`9075`.Fragment {
    package func compiled(statementType: String) -> Self {
        do throws(ISO.`9075`.Value.Failure) {
            return Self(try SQLite().inline(self))
        } catch {
            preconditionFailure("A '\(statementType)' statement cannot inline \(error.description)")
        }
    }
}

extension ISO.`9075`.Fragment {
    static func jsonEncoded<V: SQL.Query.Representable>(
        _ value: some SQL.Query.Expression<V>
    ) -> ISO.`9075`.Fragment {
        V._queryFragment(jsonEncoding: value.argumentFragment)
    }

    static func jsonSetArguments<Root, Context, Member>(
        _ objectFunction: ISO.`9075`.Fragment,
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, Root>, SQLite.JSON.Path<Context, Member>>,
        _ value: ISO.`9075`.Fragment
    ) -> ISO.`9075`.Fragment {
        let path = SQLite.JSON.Path()[keyPath: path]
        guard let caseName = path.caseName
        else {
            return "\(text: path.pathString), \(value)"
        }
        return """
            \(text: "$" + path.components.dropLast().joined()), \
            \(objectFunction)(\(text: caseName), \(value))
            """
    }

    static func jsonArguments<Root, Context, Member>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, Root>, SQLite.JSON.Path<Context, Member>>,
        appending suffix: String = ""
    ) -> ISO.`9075`.Fragment {
        "\(text: SQLite.JSON.Path()[keyPath: path].pathString + suffix)"
    }

    static func jsonArguments<Root, Context, Member>(
        _ path: KeyPath<SQLite.JSON.Path<_JSONPathRoot, Root>, SQLite.JSON.Path<Context, Member>>,
        appending suffix: String = "",
        _ value: ISO.`9075`.Fragment
    ) -> ISO.`9075`.Fragment {
        "\(jsonArguments(path, appending: suffix)), \(value)"
    }
}
