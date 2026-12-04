import ISO_9075_Foundation
public import SQL
public import Time

extension SQLite {
    public protocol FTS5: SQL.Table {}
}

extension SQL.TableDefinition where QueryValue: SQLite.FTS5 {
    public func bm25(
        _ rankings: KeyValuePairs<PartialKeyPath<QueryValue>, Double> = [:]
    ) -> some SQL.QueryExpression<Double> {
        var queryFragments: [ISO.`9075`.Fragment] = ["\(quote: QueryValue.tableName)"]
        if !rankings.isEmpty {
            var columnNameToRanking: ISO.`9075`.Fragment = """
                CASE "name"
                """
            for (keyPath, ranking) in rankings {
                guard let column = Self.allColumns.first(where: { $0.keyPath == keyPath }) else {
                    preconditionFailure("Key path cannot be used in 'bm25': \(keyPath) is not a column of \(QueryValue.self)")
                }
                columnNameToRanking.append(
                    """
                     WHEN \(bind: column.name) THEN \(ranking)
                    """
                )
            }
            columnNameToRanking.append(" ELSE 1 END")
            for offset in Self.writableColumns.indices {
                queryFragments.append(
                    """
                    (SELECT \(columnNameToRanking) \
                    FROM pragma_table_info(\(text: QueryValue.tableName)) \
                    WHERE "cid" = \(offset))
                    """
                )
            }
        }
        return SQL.Expression("bm25(\(queryFragments.joined(separator: ", ")))")
    }

    public func match(_ pattern: some StringProtocol) -> some SQL.QueryExpression<Bool> {
        SQL.Expression(
            """
            (\(QueryValue.self) MATCH \(bind: "\(pattern)"))
            """
        )
    }

    public var rank: some SQL.QueryExpression<Double?> {
        SQL.Expression(
            """
            \(QueryValue.self)."rank"
            """
        )
    }
}

extension SQL.TableColumnExpression
where
    Root: SQLite.FTS5,
    Value.QueryOutput: _OptionalPromotable,
    Value.QueryOutput._Optionalized.Wrapped: StringProtocol
{
    public func highlight(
        _ open: some StringProtocol,
        _ close: some StringProtocol
    ) -> some SQL.QueryExpression<Value> {
        SQL.Expression(
            """
            highlight(\
            \(quote: Root.tableName), \
            (\(cid)),
            \(text: "\(open)"), \
            \(text: "\(close)")\
            )
            """
        )
    }

    public func match(_ pattern: some StringProtocol) -> some SQL.QueryExpression<Bool> {
        Root.columns.match("\(name):\(ISO.`9075`.Identifier("\(pattern)").delimited)")
    }

    public func snippet(
        _ open: some StringProtocol,
        _ close: some StringProtocol,
        _ ellipsis: some StringProtocol,
        _ tokens: Cardinal
    ) -> some SQL.QueryExpression<Value> {
        SQL.Expression(
            """
            snippet(\
            \(quote: Root.tableName), \
            (\(cid)),
            \(text: "\(open)"), \
            \(text: "\(close)"), \
            \(text: "\(ellipsis)"), \
            \(raw: tokens.description)\
            )
            """
        )
    }

    @_disfavoredOverload
    @available(*, deprecated, message: "rewrite: snippet($0, $1, $2, Cardinal(UInt($3)))")
    public func snippet(
        _ open: some StringProtocol,
        _ close: some StringProtocol,
        _ ellipsis: some StringProtocol,
        _ tokens: some BinaryInteger
    ) -> some SQL.QueryExpression<Value> {
        snippet(open, close, ellipsis, Cardinal(UInt(tokens)))
    }
}

extension SQL.TableColumnExpression {
    fileprivate var cid: some SQL.Statement<Int> {
        SQL.Expression(
            """
            SELECT "cid" FROM pragma_table_info(\(text: Root.tableName)) \
            WHERE "name" = \(text: name)
            """
        )
    }
}

extension Optional: SQLite.FTS5 where Wrapped: SQLite.FTS5 {}

extension SQL.TableAlias: SQLite.FTS5 where Base: SQLite.FTS5 {}
