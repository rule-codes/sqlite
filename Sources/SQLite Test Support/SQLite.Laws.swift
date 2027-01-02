#if SQL
    internal import ISO_9075_3
    internal import Order
    public import SQL
    public import SQLite
    public import SQLite_SQL

    extension SQLite {
        public enum Laws {}
    }

    extension SQLite.Laws {
        public static func keeps<Value: SQLite.Affinity.`Protocol` & Equatable>(
            _ value: Value,
            on connection: borrowing SQLite.Connection
        ) -> Bool where Value.QueryOutput == Value {
            do throws(ISO.`9075`.`3`.Error) {
                let sql = "SELECT CAST(? AS \(Value.affinity.rawValue))"
                return try Value.row(connection, sql: sql, arguments: value) == value
            } catch {
                return false
            }
        }

        public static func orders(_ collation: some SQLite_SQL::SQLite.Collation, _ texts: [String]) -> Bool {
            texts.allSatisfy { first in
                texts.allSatisfy { second in
                    let forth = compare(collation, first, second)
                    guard forth == reversed(compare(collation, second, first)) else { return false }
                    if first == second { return forth == .equal }
                    return texts.allSatisfy { third in
                        guard forth == compare(collation, second, third) else { return true }
                        return compare(collation, first, third) == forth
                    }
                }
            }
        }

        public static func searches<Row: SQLite.FTS5>(
            _: Row.Type,
            for pattern: String,
            on connection: borrowing SQLite.Connection
        ) -> Bool {
            do throws(ISO.`9075`.`3`.Error) {
                return try Row.where { $0.match(pattern) }.fetch.count(connection) > 0
            } catch {
                return false
            }
        }

        public static func declares(_ function: some SQLite_SQL::SQLite.Function.`Protocol`) -> Bool {
            !function.name.isEmpty && (function.argumentCount ?? 0) >= 0
        }

        public static func registers(
            scalar function: some SQLite_SQL::SQLite.Function.Scalar,
            on connection: borrowing SQLite.Connection
        ) -> Bool {
            connection.add(function: function)
            return lists(function, on: connection)
        }

        public static func registers(
            aggregate function: some SQLite_SQL::SQLite.Function.Aggregate,
            on connection: borrowing SQLite.Connection
        ) -> Bool {
            connection.add(function: function)
            return lists(function, on: connection)
        }

        public static func registers(
            window function: some SQLite_SQL::SQLite.Function.Window,
            on connection: borrowing SQLite.Connection
        ) -> Bool {
            connection.add(function: function)
            return lists(function, on: connection)
        }

        public static func repeats<Request: SQLite.Request>(
            _ request: Request,
            on connection: borrowing SQLite.Connection
        ) -> Bool where Request.Value: Equatable {
            do throws(ISO.`9075`.`3`.Error) {
                let first = try request.fetch(connection)
                return try request.fetch(connection) == first
            } catch {
                return false
            }
        }

        public static func tokenizes<Tokenizer: SQLite.Tokenizer.`Protocol`>(
            _: Tokenizer.Type,
            _ text: String,
            arguments: [String] = []
        ) -> Bool {
            do throws(SQLite.Error) {
                let tokens = try Tokenizer(arguments: arguments).tokens(in: text, for: .document, base: [])
                return !Tokenizer.name.isEmpty
                    && tokens.allSatisfy { $0.range.lowerBound >= 0 && $0.range.upperBound <= text.utf8.count }
            } catch {
                return false
            }
        }

        private static func lists(
            _ function: some SQLite_SQL::SQLite.Function.`Protocol`,
            on connection: borrowing SQLite.Connection
        ) -> Bool {
            do throws(ISO.`9075`.`3`.Error) {
                let sql = "SELECT count(*) FROM pragma_function_list WHERE lower(name) = lower(?) AND narg = ?"
                let count = try Int.row(connection, sql: sql, arguments: function.name, function.argumentCount ?? -1)
                return (count ?? 0) > 0
            } catch {
                return false
            }
        }

        private static func compare(
            _ collation: some SQLite_SQL::SQLite.Collation,
            _ first: String,
            _ second: String
        ) -> Order.Comparison {
            collation.compare(first.utf8.span.bytes, second.utf8.span.bytes)
        }

        private static func reversed(_ comparison: Order.Comparison) -> Order.Comparison {
            switch comparison {
            case .less: .greater
            case .equal: .equal
            case .greater: .less
            }
        }
    }
#endif
